defmodule AshStac.Ash.Domain do
  @moduledoc """
  Optional Ash domain for STAC resources backed by `AshStac.Pgstac`.

  Use this domain when a host Ash application wants manual resource actions.
  Call `AshStac.Pgstac` directly when Ash resources do not add value.
  """

  use Ash.Domain

  resources do
    resource(AshStac.Ash.Collection)
    resource(AshStac.Ash.Item)
  end
end
