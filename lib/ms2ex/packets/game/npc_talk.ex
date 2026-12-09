defmodule Ms2ex.Packets.NpcTalk do
  @moduledoc """
  NpcTalk packet builders.

  Dialogue frames carry `(state_id, index, button)`; the client renders the
  dialogue text from its own script data for that state id + index.
  """

  @behaviour Ms2ex.Packets.Spec

  import Ms2ex.Packets.PacketWriter

  @close 0x00
  @respond 0x01
  @continue 0x02
  @update 0x04

  # NpcTalkType flags
  @type_talk 0x02
  @type_select 0x08

  # NpcTalkButton values
  @button_none 0x00
  @button_close 0x03
  @button_next 0x04
  @button_selectable_talk 0x05
  @button_quest_accept 0x06
  @button_quest_complete 0x07
  @button_quest_progress 0x08
  @button_selectable_distractor 0x09

  def close do
    __MODULE__
    |> build()
    |> put_byte(@close)
  end

  # Respond(npcObjectId, talkType, dialogue): opens the talk UI on an npc.
  # The npc kind resolves dialogue buttons for states that don't carry an
  # explicit one (vendor/storage npcs close instead of offering a selection)
  def respond(object_id, talk_type, state, kind \\ nil) do
    {state_id, index, button} = dialogue(state, 0, talk_type, kind)

    __MODULE__
    |> build()
    |> put_byte(@respond)
    |> put_int(object_id)
    |> put_byte(talk_type)
    |> put_int(state_id)
    |> put_int(index)
    |> put_int(button)
  end

  # Continue(talkType, questId, dialogue): advances a talk to a script page
  # (the next page of a state, a state picked through a distractor, or the
  # first page of a quest/talk script entered from the choice menu)
  def continue(talk_type, quest_id, state, index \\ 0) do
    {state_id, index, button} = dialogue(state, index, talk_type, nil)

    __MODULE__
    |> build()
    |> put_byte(@continue)
    |> put_byte(talk_type)
    |> put_int(quest_id)
    |> put_int(state_id)
    |> put_int(index)
    |> put_int(button)
  end

  # Update(text, voiceId, illust): cinematic/event script text
  def update(text, voice_id \\ "", illust \\ "") do
    __MODULE__
    |> build()
    |> put_byte(@update)
    |> put_ustring(text)
    |> put_ustring(voice_id)
    |> put_ustring(illust)
  end

  @impl true
  def commands, do: %{close: @close, respond: @respond, continue: @continue, update: @update}

  @impl true
  def spec(@close), do: []

  def spec(@respond) do
    [object_id: :int, talk_type: :byte, state_id: :int, index: :int, button: :int]
  end

  def spec(@continue) do
    [talk_type: :byte, quest_id: :int, state_id: :int, index: :int, button: :int]
  end

  def spec(@update), do: [text: :ustring, voice_id: :ustring, illust: :ustring]

  @doc "Talk-type flag for a script state (:script -> talk, :select -> select)."
  def state_talk_type(%{type: :select}), do: @type_select
  def state_talk_type(_state), do: @type_talk

  defp dialogue(%{} = state, index, talk_type, kind) do
    {state[:id] || 0, index, button(state, index, talk_type, kind)}
  end

  defp dialogue(nil, _index, _talk_type, _kind), do: {0, 0, @button_none}

  # Dialogue buttons for the page at `index`: an explicit content button
  # wins, then pages that carry distractors offer their selectable options,
  # then every page but the last offers "next". The last page falls back to
  # the select-menu button or to the state type's closing button (quest
  # states resolve to their band: 100s accept / 200s progress / 300s
  # complete).
  defp button(state, index, talk_type, kind) do
    contents = state[:contents] || []

    case Enum.at(contents, index) do
      nil ->
        @button_none

      content ->
        cond do
          content[:button_type] not in [nil, 0] -> content.button_type
          distractors?(content) -> @button_selectable_distractor
          index < length(contents) - 1 -> @button_next
          band(talk_type, @type_select) != 0 -> @button_selectable_talk
          true -> last_page_button(state, kind)
        end
    end
  end

  # select pages double as the talk choice menu when the select flag is set;
  # on vendor and storage npcs they are a plain greeting (the client closes
  # the dialogue and reveals the shop/storage window), elsewhere they offer
  # the selectable talk
  defp last_page_button(%{type: :select}, kind) do
    if shop_kind?(kind) or kind == 2, do: @button_none, else: @button_selectable_talk
  end

  defp last_page_button(%{type: :quest, id: id}, _kind) when is_integer(id),
    do: quest_band_button(id)

  defp last_page_button(_state, _kind), do: @button_close

  defp shop_kind?(1), do: true
  defp shop_kind?(kind) when kind > 10 and kind < 20, do: true
  defp shop_kind?(_kind), do: false

  defp band(a, b), do: Bitwise.band(a, b)

  defp quest_band_button(id) do
    case div(id, 100) do
      1 -> @button_quest_accept
      2 -> @button_quest_progress
      3 -> @button_quest_complete
      _ -> @button_close
    end
  end

  defp distractors?(%{distractors: distractors}) when is_list(distractors),
    do: distractors != []

  defp distractors?(_content), do: false
end
