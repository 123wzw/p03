defmodule WhiteboardWeb.ConnCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      import Plug.Conn
      import Phoenix.ConnTest
      import WhiteboardWeb.ConnCase

      @endpoint WhiteboardWeb.Endpoint
    end
  end

  setup tags do
    Whiteboard.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
