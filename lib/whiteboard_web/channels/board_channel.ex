defmodule WhiteboardWeb.BoardChannel do
  use WhiteboardWeb, :channel

  alias Whiteboard.Boards
  alias Whiteboard.DrawingBuffer
  alias WhiteboardWeb.CursorThrottle
  alias WhiteboardWeb.BoardChannel.Monitor

  @max_messages_per_second 60
  @rate_limit_window_ms 1_000
  @max_message_queue_size 1000

  @impl true
  def join("board:" <> board_id, _payload, socket) do
    with {:ok, board} <- Boards.get_board(board_id) do
      user_id = :erlang.unique_integer([:positive]) |> Integer.to_string()

      socket =
        socket
        |> assign(:board_id, board_id)
        |> assign(:user_id, user_id)
        |> assign(:message_timestamps, [])

      Monitor.track_connection(board_id, user_id)
      Monitor.inc_messages_received()

      send(self(), :after_join)

      {:ok, %{userId: user_id}, socket}
    else
      {:error, :not_found} ->
        {:error, %{reason: "board not found"}}
    end
  end

  @impl true
  def terminate(_reason, socket) do
    board_id = socket.assigns[:board_id]
    user_id = socket.assigns[:user_id]

    if board_id && user_id do
      Monitor.untrack_connection(board_id, user_id)
    end

    :ok
  end

  @impl true
  def handle_info(:after_join, socket) do
    board_id = socket.assigns[:board_id]
    drawings = Boards.list_drawings(board_id)
    push(socket, "initial_state", %{drawings: drawings})
    {:noreply, socket}
  end

  @impl true
  def handle_info({:cursor, payload}, socket) do
    push(socket, "cursor", payload)
    {:noreply, socket}
  end

  @impl true
  def handle_in("draw", %{"type" => type, "data" => data, "userId" => user_id} = _payload, socket) do
    Monitor.inc_messages_received()

    case check_rate_limit(socket) do
      {:ok, socket} ->
        board_id = socket.assigns[:board_id]
        timestamp = DateTime.utc_now()
        drawing_id = Ecto.UUID.generate()

        broadcast_payload = %{
          id: drawing_id,
          type: type,
          data: data,
          userId: user_id,
          timestamp: timestamp
        }

        DrawingBuffer.enqueue(%{
          board_id: board_id,
          user_id: user_id,
          type: type,
          data: data,
          timestamp: timestamp
        })

        broadcast!(socket, "draw", broadcast_payload)
        Monitor.inc_messages_sent()
        {:noreply, socket}

      {:rate_limited, socket} ->
        {:reply, {:error, %{reason: "rate_limited"}}, socket}
    end
  end

  @impl true
  def handle_in("cursor", %{"x" => x, "y" => y, "userId" => user_id}, socket) do
    board_id = socket.assigns[:board_id]
    CursorThrottle.update(board_id, user_id, x, y)
    {:noreply, socket}
  end

  @impl true
  def handle_in("clear_board", _payload, socket) do
    Monitor.inc_messages_received()

    board_id = socket.assigns[:board_id]
    Task.start(fn -> Boards.delete_drawings(board_id) end)
    broadcast!(socket, "clear_board", %{})
    Monitor.inc_messages_sent()
    {:noreply, socket}
  end

  @impl true
  def handle_in("undo", %{"drawingId" => drawing_id}, socket) do
    Monitor.inc_messages_received()

    broadcast!(socket, "undo", %{drawingId: drawing_id})
    Monitor.inc_messages_sent()
    {:noreply, socket}
  end

  @impl true
  def handle_in("batch_draw", %{"drawings" => drawings, "userId" => user_id}, socket) do
    Monitor.inc_messages_received()

    case check_rate_limit(socket) do
      {:ok, socket} ->
        board_id = socket.assigns[:board_id]
        timestamp = DateTime.utc_now()

        batch_payload =
          Enum.map(drawings, fn %{"type" => type, "data" => data} = d ->
            drawing_id = Map.get(d, "id") || Ecto.UUID.generate()

            DrawingBuffer.enqueue(%{
              board_id: board_id,
              user_id: user_id,
              type: type,
              data: data,
              timestamp: timestamp
            })

            %{
              id: drawing_id,
              type: type,
              data: data,
              userId: user_id,
              timestamp: timestamp
            }
          end)

        broadcast!(socket, "batch_draw", %{drawings: batch_payload})
        Monitor.inc_messages_sent()
        {:noreply, socket}

      {:rate_limited, socket} ->
        {:reply, {:error, %{reason: "rate_limited"}}, socket}
    end
  end

  @impl true
  def handle_in("restore_version", %{"version" => version} = _payload, socket) do
    Monitor.inc_messages_received()

    board_id = socket.assigns[:board_id]

    case Boards.get_board_state_at_version(board_id, version) do
      {:ok, state} ->
        restore_timestamp =
          case state do
            %Whiteboard.Boards.Snapshot{inserted_at: ts} -> ts
            %{timestamp: ts} -> ts
          end

        Task.start(fn ->
          Boards.delete_drawings_after(board_id, restore_timestamp)
        end)

        drawings =
          case state do
            %Whiteboard.Boards.Snapshot{state: %{"drawings" => drawings}} -> drawings
            %{drawings: drawings} -> drawings
          end

        broadcast!(socket, "restore_version", %{
          version: version,
          drawings: drawings,
          timestamp: restore_timestamp
        })

        Monitor.inc_messages_sent()
        {:noreply, socket}

      {:error, :not_found} ->
        {:reply, {:error, %{reason: "version not found"}}, socket}
    end
  end

  @impl true
  def handle_in("create_snapshot", %{"name" => name} = payload, socket) do
    Monitor.inc_messages_received()

    board_id = socket.assigns[:board_id]

    with {:ok, board} <- Boards.get_board(board_id) do
      current_state = %{
        drawings: Enum.map(board.drawings, fn d ->
          %{
            id: d.id,
            type: d.type,
            data: d.data,
            userId: d.user_id,
            timestamp: d.timestamp
          }
        end)
      }

      snapshot_attrs = %{
        board_id: board_id,
        name: name,
        description: Map.get(payload, "description"),
        created_by: Map.get(payload, "userId"),
        state: current_state
      }

      case Boards.create_snapshot(snapshot_attrs) do
        {:ok, snapshot} ->
          broadcast!(socket, "snapshot_created", %{
            id: snapshot.id,
            name: snapshot.name,
            created_at: snapshot.inserted_at
          })

          Monitor.inc_messages_sent()

          {:reply, {:ok, %{snapshotId: snapshot.id}}, socket}

        {:error, changeset} ->
          {:reply, {:error, %{errors: translate_errors(changeset)}}, socket}
      end
    end
  end

  @impl true
  def handle_out(event, payload, socket) do
    msg_count = :erlang.process_info(self(), :message_queue_len) |> elem(1)

    if msg_count < @max_message_queue_size do
      Monitor.inc_messages_sent()
      {:push, payload, socket}
    else
      :noreply
    end
  end

  defp check_rate_limit(socket) do
    now = :erlang.system_time(:millisecond)
    timestamps = socket.assigns[:message_timestamps]

    cutoff = now - @rate_limit_window_ms
    valid_timestamps = Enum.filter(timestamps, fn ts -> ts > cutoff end)
    count = length(valid_timestamps)

    if count < @max_messages_per_second do
      {:ok, assign(socket, :message_timestamps, [now | valid_timestamps])}
    else
      {:rate_limited, assign(socket, :message_timestamps, valid_timestamps)}
    end
  end

  defp translate_errors(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end
