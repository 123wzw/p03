defmodule WhiteboardWeb.CursorThrottle do
  use GenServer

  @throttle_ms 50

  defmodule State do
    defstruct pending: %{}, timer: nil
  end

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %State{}, name: __MODULE__)
  end

  def update(board_id, user_id, x, y) do
    GenServer.cast(__MODULE__, {:update, board_id, user_id, x, y})
  end

  @impl true
  def init(state) do
    {:ok, schedule_broadcast(state)}
  end

  @impl true
  def handle_cast({:update, board_id, user_id, x, y}, state) do
    key = {board_id, user_id}
    pending = Map.put(state.pending, key, {x, y})
    {:noreply, %{state | pending: pending}}
  end

  @impl true
  def handle_info(:broadcast, state) do
    grouped =
      Enum.reduce(state.pending, %{}, fn {{board_id, user_id}, {x, y}}, acc ->
        Map.update(acc, board_id, %{user_id => {x, y}}, fn users ->
          Map.put(users, user_id, {x, y})
        end)
      end)

    Enum.each(grouped, fn {board_id, users} ->
      cursors =
        Enum.map(users, fn {uid, {cx, cy}} ->
          %{userId: uid, x: cx, y: cy}
        end)

      WhiteboardWeb.Endpoint.broadcast(
        "board:#{board_id}",
        "cursor_batch",
        %{cursors: cursors}
      )
    end)

    new_state =
      state
      |> Map.put(:pending, %{})
      |> schedule_broadcast()

    {:noreply, new_state}
  end

  defp schedule_broadcast(state) do
    timer = Process.send_after(self(), :broadcast, @throttle_ms)
    %{state | timer: timer}
  end
end
