defmodule WhiteboardWeb.HistoryControllerTest do
  use WhiteboardWeb.ConnCase

  alias Whiteboard.Boards

  setup do
    {:ok, board} = Boards.create_board(%{name: "Test Board"})

    {:ok, _drawing1} =
      Boards.create_drawing(%{
        board_id: board.id,
        user_id: "user1",
        type: "path",
        data: %{"points" => [[0, 0], [10, 10]]},
        timestamp: DateTime.utc_now()
      })

    :timer.sleep(10)

    {:ok, _drawing2} =
      Boards.create_drawing(%{
        board_id: board.id,
        user_id: "user2",
        type: "circle",
        data: %{"x" => 50, "y" => 50, "r" => 30},
        timestamp: DateTime.utc_now()
      })

    %{board: board}
  end

  test "GET /api/boards/:id/history returns paginated history", %{conn: conn, board: board} do
    conn = get(conn, "/api/boards/#{board.id}/history")
    response = json_response(conn, 200)

    assert %{
      "data" => %{
        "entries" => entries,
        "total_count" => 2,
        "limit" => 100,
        "offset" => 0
      }
    } = response

    assert length(entries) == 2
  end

  test "GET /api/boards/:id/history with pagination", %{conn: conn, board: board} do
    conn = get(conn, "/api/boards/#{board.id}/history?limit=1&offset=0")
    response = json_response(conn, 200)

    assert %{
      "data" => %{
        "entries" => entries,
        "total_count" => 2,
        "limit" => 1,
        "offset" => 0
      }
    } = response

    assert length(entries) == 1
  end

  test "GET /api/boards/:id/snapshots returns empty list", %{conn: conn, board: board} do
    conn = get(conn, "/api/boards/#{board.id}/snapshots")
    response = json_response(conn, 200)
    assert %{"data" => []} = response
  end

  test "POST /api/boards/:id/snapshots creates a snapshot", %{conn: conn, board: board} do
    conn =
      post(conn, "/api/boards/#{board.id}/snapshots", %{
        name: "My Snapshot",
        description: "Test snapshot"
      })

    response = json_response(conn, 201)

    assert %{
      "data" => %{
        "id" => _,
        "name" => "My Snapshot",
        "description" => "Test snapshot"
      }
    } = response
  end

  test "GET /api/boards/:id/snapshots/:id returns snapshot", %{conn: conn, board: board} do
    {:ok, snapshot} =
      Boards.create_snapshot(%{
        board_id: board.id,
        name: "Test Snapshot",
        state: %{"drawings" => []}
      })

    conn = get(conn, "/api/boards/#{board.id}/snapshots/#{snapshot.id}")
    response = json_response(conn, 200)

    assert %{
      "data" => %{
        "id" => snapshot_id,
        "name" => "Test Snapshot"
      }
    } = response

    assert snapshot_id == snapshot.id
  end

  test "DELETE /api/boards/:id/snapshots/:id deletes snapshot", %{conn: conn, board: board} do
    {:ok, snapshot} =
      Boards.create_snapshot(%{
        board_id: board.id,
        name: "Test Snapshot",
        state: %{"drawings" => []}
      })

    conn = delete(conn, "/api/boards/#{board.id}/snapshots/#{snapshot.id}")
    assert response(conn, 204)
  end
end
