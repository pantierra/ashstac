defmodule AshStac.Integration.PgstacIntegrationTest do
  use ExUnit.Case, async: false

  alias AshStac.Pgstac

  @moduletag :integration

  setup_all do
    opts = [
      hostname: System.get_env("PGHOST", "localhost"),
      port: System.get_env("PGPORT", "5439") |> String.to_integer(),
      username: System.get_env("PGUSER", "username"),
      password: System.get_env("PGPASSWORD", "password"),
      database: System.get_env("PGDATABASE", "postgis")
    ]

    {:ok, conn} = Postgrex.start_link(opts)

    on_exit(fn ->
      if Process.alive?(conn), do: GenServer.stop(conn)
    end)

    %{conn: conn}
  end

  test "checks pgSTAC and reads seeded data", %{conn: conn} do
    assert {:ok, _versions} = Pgstac.check(conn)
    assert {:ok, collection} = Pgstac.get_collection(conn, "example-cogs")
    assert collection.id == "example-cogs"

    assert {:ok, [%AshStac.Item{id: "example-item"}]} =
             Pgstac.search_items(conn, %{"collections" => ["example-cogs"], "limit" => 1})
  end

  test "returns raw pgSTAC search metadata", %{conn: conn} do
    assert {:ok, feature_collection} =
             Pgstac.search(conn, %{"collections" => ["example-cogs"], "limit" => 1})

    assert feature_collection["type"] == "FeatureCollection"
    assert feature_collection["numberReturned"] == 1

    assert [%{"rel" => "self"} | _rest] =
             Enum.filter(feature_collection["links"], &(&1["rel"] == "self"))

    assert [%{"id" => "example-item"}] = feature_collection["features"]
  end

  test "keeps fields projections in raw search results", %{conn: conn} do
    query = %{
      "collections" => ["example-cogs"],
      "limit" => 1,
      "fields" => %{
        "include" => ["id", "collection", "properties.datetime"],
        "exclude" => []
      }
    }

    assert {:ok, feature_collection} = Pgstac.search(conn, query)

    assert [%{"id" => "example-item", "properties" => %{"datetime" => _datetime}} = feature] =
             feature_collection["features"]

    refute Map.has_key?(feature, "geometry")
    assert {:error, errors} = Pgstac.search_items(conn, query)
    assert {:missing_field, "geometry"} in errors
  end
end
