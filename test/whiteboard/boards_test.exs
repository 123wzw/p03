defmodule Whiteboard.BoardsTest do
  use Whiteboard.DataCase

  alias Whiteboard.Boards

  describe "boards" do
    @valid_attrs %{name: "Test Board", description: "A test board", created_by: "user1"}
    @update_attrs %{name: "Updated Board"}
    @invalid_attrs %{name: nil}

    test "list_boards/0 returns all boards" do
      {:ok, board} = Boards.create_board(@valid_attrs)
      boards = Boards.list_boards()
      assert length(boards) == 1
    end

    test "get_board!/1 returns the board with given id" do
      {:ok, board} = Boards.create_board(@valid_attrs)
      fetched_board = Boards.get_board!(board.id)
      assert fetched_board.id == board.id
    end

    test "create_board/1 with valid data creates a board" do
      assert {:ok, %Boards.Board{} = board} = Boards.create_board(@valid_attrs)
      assert board.name == "Test Board"
    end

    test "create_board/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Boards.create_board(@invalid_attrs)
    end

    test "update_board/2 with valid data updates the board" do
      {:ok, board} = Boards.create_board(@valid_attrs)
      assert {:ok, %Boards.Board{} = board} = Boards.update_board(board, @update_attrs)
      assert board.name == "Updated Board"
    end

    test "delete_board/1 deletes the board" do
      {:ok, board} = Boards.create_board(@valid_attrs)
      assert {:ok, %Boards.Board{}} = Boards.delete_board(board)
    end
  end

  describe "drawings" do
    @board_attrs %{name: "Test Board"}
    @drawing_attrs %{
      type: "path",
      data: %{"points" => [[0, 0], [100, 100]},
      user_id: "user1",
      timestamp: DateTime.utc_now()
    }

    test "create_drawing/1 with valid data creates a drawing" do
      {:ok, board} = Boards.create_board(@board_attrs)
      attrs = Map.put(@drawing_attrs, :board_id, board.id)
      assert {:ok, %Boards.Drawing{} = drawing} = Boards.create_drawing(attrs)
      assert drawing.type == "path"
    end

    test "list_drawings/1 returns drawings for board" do
      {:ok, board} = Boards.create_board(@board_attrs)
      attrs = Map.put(@drawing_attrs, :board_id, board.id)
      {:ok, _drawing} = Boards.create_drawing(attrs)
      drawings = Boards.list_drawings(board.id)
      assert length(drawings) == 1
    end

    test "delete_drawings_after/2 deletes drawings after timestamp" do
      {:ok, board} = Boards.create_board(@board_attrs)
      attrs = Map.put(@drawing_attrs, :board_id, board.id)
      {:ok, drawing} = Boards.create_drawing(attrs)

      :timer.sleep(10)
      future_time = DateTime.utc_now()

      assert Boards.delete_drawings_after(board.id, future_time)
      drawings = Boards.list_drawings(board.id)
      assert length(drawings) == 0
    end
  end

  describe "snapshots" do
    @board_attrs %{name: "Test Board"}

    test "create_snapshot/1 with valid data creates a snapshot" do
      {:ok, board} = Boards.create_board(@board_attrs)

      attrs = %{
        board_id: board.id,
        name: "Test Snapshot",
        state: %{"drawings" => []}
      }

      assert {:ok, %Boards.Snapshot{} = snapshot} = Boards.create_snapshot(attrs)
      assert snapshot.name == "Test Snapshot"
    end

    test "list_snapshots/1 returns snapshots for board" do
      {:ok, board} = Boards.create_board(@board_attrs)

      Boards.create_snapshot(%{
        board_id: board.id,
        name: "Snapshot 1",
        state: %{"drawings" => []}
      })

      Boards.create_snapshot(%{
        board_id: board.id,
        name: "Snapshot 2",
        state: %{"drawings" => []}
      })

      snapshots = Boards.list_snapshots(board.id)
      assert length(snapshots) == 2
    end

    test "get_snapshot/1 returns snapshot" do
      {:ok, board} = Boards.create_board(@board_attrs)

      {:ok, snapshot} =
        Boards.create_snapshot(%{
          board_id: board.id,
          name: "Test Snapshot",
          state: %{"drawings" => []}
        })

      assert {:ok, fetched} = Boards.get_snapshot(snapshot.id)
      assert fetched.id == snapshot.id
    end

    test "get_snapshot/1 returns error for non-existent" do
      assert {:error, :not_found} = Boards.get_snapshot("non-existent-id")
    end

    test "delete_snapshot/1 deletes the snapshot" do
      {:ok, board} = Boards.create_board(@board_attrs)

      {:ok, snapshot} =
        Boards.create_snapshot(%{
          board_id: board.id,
          name: "Test Snapshot",
          state: %{"drawings" => []}
        })

      assert {:ok, %Boards.Snapshot{}} = Boards.delete_snapshot(snapshot)
    end
  end

  describe "history" do
    @board_attrs %{name: "Test Board"}

    test "get_board_state_at/2 returns state at timestamp" do
      {:ok, board} = Boards.create_board(@board_attrs)

      {:ok, _drawing1} =
        Boards.create_drawing(%{
          board_id: board.id,
          user_id: "user1",
          type: "path",
          data: %{"points" => [[0, 0], [10, 10]},
          timestamp: DateTime.utc_now()
        })

      :timer.sleep(10)
      timestamp = DateTime.utc_now()

      {:ok, state} = Boards.get_board_state_at(board.id, timestamp)
      assert length(state.drawings) == 1
    end

    test "get_history/2 returns paginated history" do
      {:ok, board} = Boards.create_board(@board_attrs)

      Boards.create_drawing(%{
        board_id: board.id,
        user_id: "user1",
        type: "path",
        data: %{"points" => [[0, 0], [10, 10]},
        timestamp: DateTime.utc_now()
      })

      :timer.sleep(10)

      Boards.create_drawing(%{
        board_id: board.id,
        user_id: "user2",
        type: "circle",
        data: %{"x" => 50, "y" => 50, "r" => 30},
        timestamp: DateTime.utc_now()
      })

      history = Boards.get_history(board.id, limit: 10, offset: 0)
      assert history.total_count == 2
      assert length(history.entries) == 2
    end

    test "get_board_state_at_version/2 with snapshot id" do
      {:ok, board} = Boards.create_board(@board_attrs)

      {:ok, drawing} =
        Boards.create_drawing(%{
          board_id: board.id,
          user_id: "user1",
          type: "path",
          data: %{"points" => [[0, 0], [10, 10]},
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

      {:ok, state} = Boards.get_board_state_at_version(board.id, snapshot.id)
      assert %Boards.Snapshot{} = state
    end
  end
end
