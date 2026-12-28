defmodule AshStac.ApiTest do
  use ExUnit.Case, async: true

  alias AshStac.{Api, Collection, Item}

  @base_url "https://stac.example.test/api"

  test "builds collection response maps with root and self links" do
    assert {:ok, collection} = Collection.new(collection_document())

    response = Api.collection_response(collection, @base_url)

    assert response["cube:dimensions"] == %{"time" => %{"type" => "temporal"}}
    assert link(response, "root")["href"] == @base_url
    assert link(response, "self")["href"] == "#{@base_url}/collections/sentinel-2"
  end

  test "builds item response maps with root collection and self links" do
    assert {:ok, item} = Item.new(item_document())

    response = Api.item_response(item, @base_url)

    assert response["proj:epsg"] == 4326
    assert link(response, "root")["href"] == @base_url
    assert link(response, "collection")["href"] == "#{@base_url}/collections/sentinel-2"
    assert link(response, "self")["href"] == "#{@base_url}/collections/sentinel-2/items/item-1"
  end

  test "builds search response maps without changing pgSTAC metadata" do
    feature_collection = %{
      "type" => "FeatureCollection",
      "numberReturned" => 1,
      "features" => [item_document()],
      "links" => [
        %{"rel" => "self", "href" => "#{@base_url}/search", "type" => "application/json"}
      ]
    }

    response = Api.search_response(feature_collection, @base_url)

    assert response["numberReturned"] == 1
    assert [%{"id" => "item-1"}] = response["features"]
    assert link(response, "root")["href"] == @base_url
    assert length(Enum.filter(response["links"], &(&1["rel"] == "self"))) == 1
  end

  test "builds reusable encoded links" do
    assert Api.collections_link(@base_url) == %{
             "rel" => "data",
             "href" => "#{@base_url}/collections",
             "type" => "application/json"
           }

    assert Api.collection_link(@base_url, "landsat/8")["href"] ==
             "#{@base_url}/collections/landsat%2F8"

    assert Api.item_link(@base_url, "landsat/8", "item 1")["href"] ==
             "#{@base_url}/collections/landsat%2F8/items/item%201"

    assert Api.search_link(@base_url) == %{
             "rel" => "search",
             "href" => "#{@base_url}/search",
             "type" => "application/json"
           }
  end

  defp link(response, rel) do
    Enum.find(response["links"], &(&1["rel"] == rel))
  end

  defp collection_document do
    %{
      "type" => "Collection",
      "stac_version" => "1.1.0",
      "id" => "sentinel-2",
      "description" => "Sentinel-2 scenes",
      "license" => "proprietary",
      "extent" => %{
        "spatial" => %{"bbox" => [[-180, -90, 180, 90]]},
        "temporal" => %{"interval" => [["2020-01-01T00:00:00Z", nil]]}
      },
      "links" => [%{"rel" => "self", "href" => "#{@base_url}/collections/sentinel-2"}],
      "cube:dimensions" => %{"time" => %{"type" => "temporal"}}
    }
  end

  defp item_document do
    %{
      "type" => "Feature",
      "stac_version" => "1.1.0",
      "id" => "item-1",
      "collection" => "sentinel-2",
      "geometry" => %{"type" => "Point", "coordinates" => [0, 0]},
      "bbox" => [0, 0, 0, 0],
      "properties" => %{"datetime" => "2024-01-01T00:00:00Z"},
      "links" => [
        %{"rel" => "collection", "href" => "#{@base_url}/collections/sentinel-2"}
      ],
      "assets" => %{"data" => %{"href" => "s3://bucket/item.tif"}},
      "proj:epsg" => 4326
    }
  end
end
