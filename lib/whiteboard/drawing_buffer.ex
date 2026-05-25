defmodule Whiteboard.DrawingBuffer do
  use GenServer

  @flush_interval_ms 100
  @max_batch_size 500

  defmodule State do
    defstruct queue: :queue.new(), timer: nil, count: 0
  end

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %State{}, name: __MODULE__)
  end

  def enqueue(drawing_attrs) do
    GenServer.cast(__MODULE__, {:enqueue, drawing_attrs})
  end

  def flush do
    GenServer.call(__MODULE__, :flush)
  end

  @impl true
  def init(state) do
    {:ok, schedule_flush(state)}
  end

  @impl true
  def handle_cast({:enqueue, drawing_attrs}, state) do
    new_queue = :queue.in(drawing_attrs, state.queue)
    new_count = state.count + 1

    new_state = %{state | queue: new_queue, count: new_count}

    if new_count >= @max_batch_size do
      {:noreply, do_flush(new_state)}
    else
      {:noreply, new_state}
    end
  end

  @impl true
  def handle_info(:flush, state) do
    {:noreply, state |> do_flush() |> schedule_flush()}
  end

  @impl true
  def handle_call(:flush, _from, state) do
    new_state = do_flush(state)
    {:reply, :ok, new_state}
  end

  defp schedule_flush(state) do
    timer = Process.send_after(self(), :flush, @flush_interval_ms)
    %{state | timer: timer}
  end

  defp do_flush(%State{count: 0} = state) do
    state
  end

  defp do_flush(state) do
    {items, new_queue} = drain_queue(state.queue, @max_batch_size)
    actual_count = length(items)

    if actual_count > 0 do
      Task.start(fn ->
        bulk_insert(items)
      end)
    end

    %{state | queue: new_queue, count: max(0, state.count - actual_count)}
  end

  defp drain_queue(queue, limit) do
    drain_queue(queue, limit, [])
  end

  defp drain_queue(queue, 0, acc) do
    {Enum.reverse(acc), queue}
  end

  defp drain_queue(queue, limit, acc) do
    case :queue.out(queue) do
      {{:value, item}, new_queue} ->
        drain_queue(new_queue, limit - 1, [item | acc])

      {:empty, queue} ->
        {Enum.reverse(acc), queue}
    end
  end

  defp bulk_insert(items) do
    now = DateTime.utc_now()
    timestamps = %{inserted_at: now, updated_at: now}

    entries =
      Enum.map(items, fn attrs ->
        attrs
        |> Map.put(:id, Ecto.UUID.generate())
        |> Map.merge(timestamps)
        |> ensure_binaries()
      end)

    {inserted, _} =
      Enum.map_reduce(entries, [], fn entry, acc ->
        {entry, acc}
      end)

    try do
      Whiteboard.Repo.insert_all(Whiteboard.Boards.Drawing, entries, on_conflict: :nothing)
    rescue
      e ->
        require Logger
        Logger.error("DrawingBuffer bulk insert failed: #{Exception.message(e)}")
    end
  end

  defp ensure_binaries(map) do
    Map.new(map, fn
      {k, v} when is_map(v) -> {k, v}
      {k, v} when is_binary(v) -> {k, v}
      {k, v} -> {k, v}
    end)
  end
end
