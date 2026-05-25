defmodule WhiteboardWeb.BoardChannel.Monitor do
  use GenServer

  @metrics_interval_ms 5_000

  defmodule State do
    defstruct messages_sent: 0,
              messages_received: 0,
              active_connections: %{},
              timer: nil
  end

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %State{}, name: __MODULE__)
  end

  def track_connection(board_id, user_id) do
    GenServer.cast(__MODULE__, {:track, board_id, user_id})
  end

  def untrack_connection(board_id, user_id) do
    GenServer.cast(__MODULE__, {:untrack, board_id, user_id})
  end

  def inc_messages_sent(count \\ 1) do
    GenServer.cast(__MODULE__, {:inc_sent, count})
  end

  def inc_messages_received(count \\ 1) do
    GenServer.cast(__MODULE__, {:inc_received, count})
  end

  def get_stats do
    GenServer.call(__MODULE__, :get_stats)
  end

  @impl true
  def init(state) do
    {:ok, schedule_metrics(state)}
  end

  @impl true
  def handle_cast({:track, board_id, user_id}, state) do
    connections = Map.update(state.active_connections, board_id, MapSet.new([user_id]), fn users ->
      MapSet.put(users, user_id)
    end)

    {:noreply, %{state | active_connections: connections}}
  end

  @impl true
  def handle_cast({:untrack, board_id, user_id}, state) do
    connections =
      case Map.get(state.active_connections, board_id) do
        nil ->
          state.active_connections

        users ->
          users = MapSet.delete(users, user_id)

          if MapSet.size(users) == 0 do
            Map.delete(state.active_connections, board_id)
          else
            Map.put(state.active_connections, board_id, users)
          end
      end

    {:noreply, %{state | active_connections: connections}}
  end

  @impl true
  def handle_cast({:inc_sent, count}, state) do
    {:noreply, %{state | messages_sent: state.messages_sent + count}}
  end

  @impl true
  def handle_cast({:inc_received, count}, state) do
    {:noreply, %{state | messages_received: state.messages_received + count}}
  end

  @impl true
  def handle_call(:get_stats, _from, state) do
    total_connections =
      state.active_connections
      |> Map.values()
      |> Enum.reduce(0, fn users, acc -> acc + MapSet.size(users) end)

    stats = %{
      total_connections: total_connections,
      active_boards: map_size(state.active_connections),
      messages_sent: state.messages_sent,
      messages_received: state.messages_received
    }

    {:reply, stats, state}
  end

  @impl true
  def handle_info(:log_metrics, state) do
    total_connections =
      state.active_connections
      |> Map.values()
      |> Enum.reduce(0, fn users, acc -> acc + MapSet.size(users) end)

    require Logger

    Logger.info(
      "[Whiteboard Monitor] boards=#{map_size(state.active_connections)} " <>
        "connections=#{total_connections} " <>
        "msgs_sent=#{state.messages_sent} " <>
        "msgs_received=#{state.messages_received}"
    )

    new_state =
      state
      |> Map.put(:messages_sent, 0)
      |> Map.put(:messages_received, 0)
      |> schedule_metrics()

    {:noreply, new_state}
  end

  defp schedule_metrics(state) do
    timer = Process.send_after(self(), :log_metrics, @metrics_interval_ms)
    %{state | timer: timer}
  end
end
