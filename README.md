# Whiteboard - Real-time Collaborative Whiteboard Backend

A real-time collaborative whiteboard backend built with Elixir and Phoenix Framework.

## Features

- Real-time drawing via Phoenix Channels (WebSocket)
- Multi-node broadcasting using Phoenix PubSub
- PostgreSQL for storing board metadata and drawing history
- REST API for board lifecycle management

## Tech Stack

- **Elixir 1.14+**
- **Phoenix 1.7+**
- **Phoenix Channels** for WebSocket connections
- **Phoenix PubSub** for multi-node message broadcasting
- **PostgreSQL** for data persistence

## Architecture

### WebSocket Channel

The `BoardChannel` handles real-time communication:

- **Join**: `board:board_id` - Join a whiteboard room
- **Events**:
  - `draw` - Broadcast drawing instructions
  - `cursor` - Broadcast cursor position
  - `clear_board` - Clear the entire board
  - `undo` - Undo last drawing

### Drawing Data Format

```json
{
  "type": "path|rectangle|circle|line|text",
  "data": {
    "points": [[x1, y1], [x2, y2], ...],
    "color": "#000000",
    "strokeWidth": 2
  },
  "userId": "user_123",
  "timestamp": "2024-01-01T00:00:00Z"
}
```

### REST API

- `GET /api/boards` - List all boards
- `POST /api/boards` - Create a new board
- `GET /api/boards/:id` - Get board details
- `PUT /api/boards/:id` - Update board
- `DELETE /api/boards/:id` - Delete board

## Getting Started

### Prerequisites

- Elixir 1.14+
- Phoenix 1.7+
- PostgreSQL 12+

### Setup

1. Install dependencies
```bash
mix deps.get
```

2. Create and migrate database
```bash
mix ecto.create
mix ecto.migrate
```

3. Start the Phoenix server
```bash
mix phx.server
```

The server will be available at `http://localhost:4000`

### WebSocket Connection

Connect to WebSocket at:
```
ws://localhost:4000/socket
```

Join a board channel:
```javascript
const socket = new Socket("/socket", {})
socket.connect()

const channel = socket.channel("board:board_id", {})
channel.join()
  .receive("ok", state => { console.log("Joined", state) })
  .receive("error", resp => { console.log("Error", resp) })

// Send drawing
channel.push("draw", {
  type: "path",
  data: { points: [[0, 0], [100, 100]], color: "#ff0000" },
  userId: "user1"
})

// Receive drawings
channel.on("draw", drawing => {
  console.log("New drawing:", drawing)
})
```

### Multi-node Deployment

To deploy across multiple nodes, configure Phoenix PubSub with PG2 adapter:

```elixir
config :whiteboard, Whiteboard.PubSub,
  adapter: Phoenix.PubSub.PG2
```

Ensure all nodes are connected via Erlang distribution.

## Project Structure

```
lib/
├── whiteboard/
│   ├── application.ex      # Application supervisor
│   ├── repo.ex             # Database repository
│   ├── boards.ex           # Board context (business logic)
│   └── boards/
│       ├── board.ex        # Board schema
│       └── drawing.ex      # Drawing schema
└── whiteboard_web/
    ├── endpoint.ex         # Phoenix endpoint
    ├── router.ex           # API routes
    ├── user_socket.ex      # WebSocket socket
    ├── channels/
    │   └── board_channel.ex # Board channel (real-time)
    └── controllers/
        ├── board_controller.ex
        └── board_json.ex

priv/
└── repo/
    └── migrations/         # Database migrations
```

## License

MIT
