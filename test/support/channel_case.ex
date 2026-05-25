defmodule WhiteboardWeb.ChannelCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      import Plug.Conn
      import Phoenix.ConnTest
      import Phoenix.ChannelTest
      import WhiteboardWeb.ChannelCase

      @endpoint WhiteboardWeb.Endpoint
    end
  end

  setup tags do
    Whiteboard.DataCase.setup_sandbox(tags)
    :ok
  end
end
