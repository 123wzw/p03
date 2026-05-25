[
  inputs: ["{mix,.formatter}.exs", "{config,lib,test}/**/*.{ex,exs}"],
  line_length: 100,
  locals_without_parens: [
    assert_raise: 2,
    assert_raise: 3,
    assert_receive: 3,
    assert_received: 2,
    get_and_update_in: 3,
    get_in: 2,
    pop_in: 1,
    refute_receive: 3,
    refute_received: 2,
    update_in: 3
  ],
  import_deps: [:ecto, :ecto_sql, :phoenix],
  plugins: [Phoenix.LiveView.HTMLFormatter],
  subdirectories: ["priv/*/migrations"]
]
