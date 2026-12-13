defmodule Ms2ex.Storage.MapsRecallTest do
  use ExUnit.Case, async: true

  alias Ms2ex.Storage.Maps

  import Ms2ex.TestHelpers

  setup do
    stub_metadata(%{
      "map:100" => %{cash_call: %{recall: true}},
      "map:200" => %{cash_call: %{recall: false}},
      # a map projected before the cash-call block existed
      "map:300" => %{}
    })

    :ok
  end

  test "recall follows the map's cash-call flag" do
    assert Maps.recall_allowed?(100)
    refute Maps.recall_allowed?(200)
    # the raw data marks prohibition (default off), so an absent flag allows
    assert Maps.recall_allowed?(300)
    refute Maps.recall_allowed?(999)
  end
end
