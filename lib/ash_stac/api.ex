defmodule AshStac.Api do
  @moduledoc """
  Plain-map helpers for STAC API-style responses.

  These helpers do not provide routing, controllers, content negotiation, auth,
  or persistence. Host applications can use them to shape adapter results before
  encoding JSON.
  """

  alias AshStac.{Collection, Item}

  @json_type "application/json"

  @type link :: %{String.t() => String.t()}

  @doc """
  Adds root and self links to a Collection response map.
  """
  @spec collection_response(Collection.t() | map(), String.t()) :: map()
  def collection_response(collection, base_url) do
    document = document_map(collection)
    id = Map.fetch!(document, "id")

    append_links(document, [
      root_link(base_url),
      collection_self_link(base_url, id)
    ])
  end

  @doc """
  Adds root, collection, and self links to an Item response map.
  """
  @spec item_response(Item.t() | map(), String.t()) :: map()
  def item_response(item, base_url) do
    document = document_map(item)
    collection_id = Map.fetch!(document, "collection")
    item_id = Map.fetch!(document, "id")

    append_links(document, [
      root_link(base_url),
      collection_link(base_url, collection_id),
      item_self_link(base_url, collection_id, item_id)
    ])
  end

  @doc """
  Adds root and self links to a raw pgSTAC FeatureCollection response map.
  """
  @spec search_response(map(), String.t()) :: map()
  def search_response(feature_collection, base_url) when is_map(feature_collection) do
    append_links(feature_collection, [
      root_link(base_url),
      search_self_link(base_url)
    ])
  end

  @doc """
  Builds a root link for a STAC API.
  """
  @spec root_link(String.t()) :: link()
  def root_link(base_url), do: link("root", base_url)

  @doc """
  Builds a collections link for a STAC API.
  """
  @spec collections_link(String.t()) :: link()
  def collections_link(base_url), do: link("data", join(base_url, ["collections"]))

  @doc """
  Builds a collection link.
  """
  @spec collection_link(String.t(), String.t()) :: link()
  def collection_link(base_url, collection_id) do
    link("collection", join(base_url, ["collections", collection_id]))
  end

  @doc """
  Builds an item link.
  """
  @spec item_link(String.t(), String.t(), String.t()) :: link()
  def item_link(base_url, collection_id, item_id) do
    link("item", join(base_url, ["collections", collection_id, "items", item_id]))
  end

  @doc """
  Builds a search link.
  """
  @spec search_link(String.t()) :: link()
  def search_link(base_url), do: link("search", join(base_url, ["search"]))

  defp document_map(%Collection{} = collection), do: Collection.to_map(collection)
  defp document_map(%Item{} = item), do: Item.to_map(item)
  defp document_map(document) when is_map(document), do: document

  defp collection_self_link(base_url, collection_id) do
    link("self", join(base_url, ["collections", collection_id]))
  end

  defp item_self_link(base_url, collection_id, item_id) do
    link("self", join(base_url, ["collections", collection_id, "items", item_id]))
  end

  defp search_self_link(base_url), do: link("self", join(base_url, ["search"]))

  defp append_links(document, links) do
    Map.update(document, "links", links, &dedupe_links(&1 ++ links))
  end

  defp dedupe_links(links) do
    Enum.uniq_by(links, fn link -> {link["rel"], link["href"]} end)
  end

  defp link(rel, href), do: %{"rel" => rel, "href" => href, "type" => @json_type}

  defp join(base_url, parts) do
    path =
      Enum.map_join(parts, "/", fn part ->
        URI.encode(to_string(part), &URI.char_unreserved?/1)
      end)

    String.trim_trailing(base_url, "/") <> "/" <> path
  end
end
