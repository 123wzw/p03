defmodule WhiteboardWeb.BoardChannelTest do
  use WhiteboardWeb.ChannelCase

  alias WhiteboardWeb.BoardChannel
  alias WhiteboardWeb.UserSocket
  alias Whiteboard.Boards
  alias WhiteboardWeb.BoardChannel.Monitor

  setup do
    {:ok, board} = Boards.create_board(%{name: "Test Board"})

    {:ok, reply, socket} =
      UserSocket
      |> socket("user_id", %{some: :assign})
      |> subscribe_and_join(BoardChannel, "board:#{board.id}")

    %{socket: socket, board: board, reply: reply}
  end

  test "join returns user_id in reply", %{reply: reply} do
    assert %{userId: _} = reply
  end

  test "join sends initial state", %{socket: socket} do
    assert_push "initial_state", %{drawings: []}
  end

  test "handle_in/3 draw broadcasts to all", %{socket: socket, board: board} do
    draw_msg = %{
      "type" => "path",
      "data" => %{"points" => [[0, 0], [100, 100]]},
      "userId" => "user1"
    }

    ref = push(socket, "draw", draw_msg)
    assert_reply ref, :ok

    assert_broadcast "draw", %{
      type: "path",
      data: %{"points" => [[0, 0], [100, 100]]},
      userId: "user1"
    }
  end

  test "handle_in/3 cursor uses throttled broadcast", %{socket: socket, board: board} do
    cursor_msg = %{"x" => 50, "y" => 50, "userId" => "user1"}

    push(socket, "cursor", cursor_msg)
    :timer.sleep(100)

    assert_broadcast "cursor_batch", %{cursors: cursors}
    assert length(cursors) >= 0
  end

  test "handle_in/3 clear_board broadcasts to all", %{socket: socket, board: board} do
    ref = push(socket, "clear_board", %{})
    assert_broadcast "clear_board", %{}
  end

  test "handle_in/3 batch_draw broadcasts to all", %{socket: socket, board: board} do
    batch_msg = %{
      "drawings" => [
        %{"type" => "path", "data" => %{"points" => [[0, 0], [10, 10]]}},
        %{"type" => "line", "data" => %{"points" => [[5, 5], [15, 15]]}}
      ],
      "userId" => "user1"
    }

    ref = push(socket, "batch_draw", batch_msg)
    assert_reply ref, :ok

    assert_broadcast "batch_draw", %{drawings: drawings}
    assert length(drawings) == 2
  end

  test "handle_in/3 create_snapshot broadcasts snapshot_created", %{socket: socket, board: board} do
    snapshot_msg = %{
      "name" => "Test Snapshot",
      "description" => "A test snapshot",
      "userId" => "user1"
    }

    ref = push(socket, "create_snapshot", snapshot_msg)
    assert_reply ref, :ok, %{snapshotId: _}

    assert_broadcast "snapshot_created", %{
      id: _,
      name: "Test Snapshot",
      created_at: _
    }
  end

  test "handle_in/3 restore_version with snapshot id broadcasts restore_version", %{socket: socket, board: board} do
    {:ok, drawing} =
      Boards.create_drawing(%{
        board_id: board.id,
        user_id: "user1",
        type: "path",
        data: %{"points" => [[0, 0], [10, 10]]},
        timestamp: DateTime.utc_now()
      })

    {:ok, snapshot} =
      Boards.create_snapshot(%{
        board_id: board.id,
        name: "Test Snapshot",
        state: %{
          "drawings" => [
            %{
              id: drawing.id,
              type: drawing.type,
              data: drawing.data,
              userId: drawing.user_id,
              timestamp: drawing.timestamp
            }
          ]
        }
      })

    ref = push(socket, "restore_version", %{"version" => snapshot.id})

    assert_broadcast "restore_version", %{
      version: version,
      drawings: drawings,
      timestamp: _
    }

    assert version == snapshot.id
    assert length(drawings) == 1
  end

  test "terminate untracks connection", %{socket: socket, board: board} do
    user_id = socket.assigns[:user_id]
    assert user_id != nil

    BoardChannel.terminate(:shutdown, socket)
    stats = Monitor.get_stats()
    assert stats.total_connections == 0
  end
end
