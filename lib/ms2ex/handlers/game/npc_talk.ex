defmodule Ms2ex.GameHandlers.NpcTalk do
  @moduledoc """
  NPC interaction flow (talk + quest selection).

  Flow: `Quest.talk` announces the quest list, `NpcTalk.respond` opens the
  dialogue. When the npc offers a quest AND has its own talk script, the
  select script opens the choice menu first (quest vs plain talk); picking
  a side re-enters the dialogue via `NpcTalk.continue` for the quest's
  script state (100s accept / 200s progress / 300s complete) or the npc's
  talk script.
  """

  alias Ms2ex.Managers
  alias Ms2ex.NpcDialogue
  alias Ms2ex.Packets
  alias Ms2ex.ScriptConditions
  alias Ms2ex.Storage

  import Packets.PacketReader
  import Ms2ex.Net.SenderSession, only: [push: 2]

  @close 0x00
  @talk 0x01
  @continue 0x02
  @quest 0x07

  # NpcTalkType flags
  @type_dialog 0x01
  @type_talk 0x02
  @type_quest 0x04
  @type_select 0x08

  # quest script state-id bands
  @accept_bounds {100, 199}
  @progress_bounds {200, 299}
  @complete_bounds {300, 399}

  def handle(packet, session) do
    {command, packet} = get_byte(packet)

    case command do
      @close ->
        Managers.Character.call(session.character_id, {:set_npc_talk, nil})
        Managers.Shop.clear_active_shop(session.character_id)

      @talk ->
        handle_talk(packet, session)

      @continue ->
        handle_continue(packet, session)

      @quest ->
        handle_quest(packet, session)

      _ ->
        :ok
    end

    :ok
  end

  # Talk: npc interaction entry point. The talk-type flags announce what the
  # npc offers (dialog/shop, quest, talk script, choice menu); the client
  # builds its options from them. Vendor shops open as part of the talk and
  # count as the dialog option.
  defp handle_talk(packet, session) do
    {npc_object_id, _packet} = get_int(packet)

    with {:ok, character} <- Managers.Character.lookup(session.character_id),
         {:ok, field_npc} <- Managers.Field.lookup_npc(character, npc_object_id) do
      talk = gather_talk(character, field_npc)
      route_talk(session, character, npc_object_id, talk)
    else
      _ -> :ok
    end
  end

  defp gather_talk(character, field_npc) do
    npc_id = field_npc.npc.id
    basic = get_in(field_npc.npc.metadata, [:basic]) || %{}
    kind = Map.get(basic, :kind) || 0
    shop_id = Map.get(basic, :shop_id) || 0
    shop? = shop_id > 0

    Managers.Quest.update_conditions(character.id, :dialogue, 1, "", 0, "", npc_id)
    Managers.Quest.update_conditions(character.id, :talk_in, 1, "", 0, "", npc_id)

    if shop? do
      Managers.Shop.load(character, shop_id, npc_id)
    end

    quests =
      character.id
      |> Managers.Quest.get_available_quests(npc_id)
      |> available_quests()

    quest_talk = first_quest_state(character, quests)
    script_state = npc_script_state(character, npc_id)
    select_state = npc_select_state(npc_id)

    # the choice menu only appears when the npc offers more than one thing
    options = Enum.count([shop?, quest_talk != nil, script_state != nil], & &1)
    select_menu? = options > 1 and select_state != nil

    %{
      npc_id: npc_id,
      kind: kind,
      shop?: shop?,
      quests: quests,
      quest_talk: quest_talk,
      script_state: script_state,
      select_state: select_state,
      select_menu?: select_menu?,
      talk_type: talk_type(kind, shop?, quest_talk, script_state, select_menu?)
    }
  end

  # kind-aware flags: service npcs (storage, beauty, black market, birthday,
  # roulette) answer with the dialog flag on top of whatever they offer;
  # story hub npcs answer with the dialog flag alone
  defp talk_type(kind, shop?, quest_talk, script_state, select_menu?) do
    talk_type =
      [
        {shop?, @type_dialog},
        {quest_talk != nil, @type_quest},
        {script_state != nil, @type_talk},
        {select_menu?, @type_select}
      ]
      |> Enum.reduce(0, fn
        {true, flag}, acc -> acc + flag
        {_false, _flag}, acc -> acc
      end)

    cond do
      kind in 100..108 ->
        @type_dialog

      service_kind?(kind) ->
        talk_type + @type_dialog

      true ->
        talk_type
    end
  end

  defp service_kind?(2), do: true
  defp service_kind?(kind) when kind in 30..39, do: true
  defp service_kind?(86), do: true
  defp service_kind?(88), do: true
  defp service_kind?(501), do: true
  defp service_kind?(_kind), do: false

  defp route_talk(session, character, npc_object_id, talk) do
    Managers.Character.call(character.id, {:set_npc_talk, nil})

    cond do
      talk.select_menu? ->
        open_choice_menu(
          session,
          character.id,
          npc_object_id,
          talk,
          talk.select_state,
          talk.talk_type
        )

      talk.quest_talk != nil ->
        {quest_id, state} = talk.quest_talk
        start_dialogue(character.id, quest_id, quest_id, @type_quest, state)
        push(session, Packets.Game.Quest.talk(npc_object_id, talk.quests))
        push(session, Packets.NpcTalk.respond(npc_object_id, @type_quest, state))

      talk.script_state == nil and talk.select_state == nil and
          (talk.shop? or service_kind?(talk.kind)) ->
        # plain vendor/service npc: the empty dialog lets the client open its
        # window (the shop/storage packets went out with the talk)
        push(session, Packets.NpcTalk.respond(npc_object_id, @type_dialog, nil, talk.kind))

      true ->
        respond_to_state(session, character.id, npc_object_id, talk)
    end
  end

  # a select page as the npc's only script: a vendor greeting closes straight
  # into the shop, others offer the selectable talk
  defp respond_to_state(session, character_id, npc_object_id, talk) do
    case talk.script_state || talk.select_state do
      nil ->
        push(session, Packets.NpcTalk.close())

      state ->
        if talk.script_state != nil do
          start_dialogue(character_id, talk.npc_id, 0, talk.talk_type, state)
        end

        push(
          session,
          Packets.NpcTalk.respond(npc_object_id, talk.talk_type, state, talk.kind)
        )
    end
  end

  # the npc offers several things: the select script renders the choice menu
  # (options ordered quests first, then dialog, then talk)
  defp open_choice_menu(session, character_id, npc_object_id, talk, select_state, talk_type) do
    Managers.Character.call(
      character_id,
      {:set_npc_talk, %{mode: :menu, npc_id: talk.npc_id, quests: talk.quests, shop?: talk.shop?}}
    )

    if band(talk_type, @type_quest) != 0 do
      push(session, Packets.Game.Quest.talk(npc_object_id, talk.quests))
    end

    push(session, Packets.NpcTalk.respond(npc_object_id, talk_type, select_state))
  end

  # Continue: the client answered the page on screen ("Next" or a picked
  # distractor). With the choice menu open the pick routes to the picked
  # quest's script or the npc's talk script; inside a script it walks to the
  # next page / goto state, ending the talk when the script is exhausted.
  defp handle_continue(packet, session) do
    {pick, _packet} = get_int(packet)

    with {:ok, character} <- Managers.Character.lookup(session.character_id),
         talk when is_map(talk) <- Map.get(character, :npc_talk) do
      route_continue(session, character, talk, pick)
    else
      _ -> push(session, Packets.NpcTalk.close())
    end
  end

  defp route_continue(session, character, %{mode: :menu} = talk, pick) do
    Managers.Character.call(character.id, {:set_npc_talk, nil})
    route_menu_pick(session, character, talk, pick)
  end

  defp route_continue(session, character, %{mode: :dialogue} = talk, pick) do
    script = Storage.Scripts.get_meta(talk.script_id)

    case NpcDialogue.advance(script, talk, pick, eligible(script, character)) do
      {:ok, state, index} ->
        Managers.Character.call(
          character.id,
          {:set_npc_talk, %{talk | state_id: state.id, index: index}}
        )

        push(session, Packets.NpcTalk.continue(talk.talk_type, talk.quest_id, state, index))

      :close ->
        Managers.Character.call(character.id, {:set_npc_talk, nil})
        push(session, Packets.NpcTalk.close())
    end
  end

  # options are ordered quests first, then the vendor dialog, then plain talk
  defp route_menu_pick(session, character, talk, pick) do
    if pick < 0 do
      push(session, Packets.NpcTalk.close())
    else
      route_menu_pick_option(session, character, talk, pick)
    end
  end

  defp route_menu_pick_option(session, character, talk, pick) do
    quests = talk.quests

    if pick < length(quests) do
      quest = Enum.fetch!(quests, pick)

      case first_quest_state(character, [quest.id]) do
        nil -> push(session, Packets.NpcTalk.close())
        {quest_id, state} -> continue_quest(session, character.id, quest_id, state)
      end
    else
      if talk[:shop?] and pick == length(quests) do
        # the dialog pick on a vendor ends the dialogue, revealing the shop
        push(session, Packets.NpcTalk.continue(@type_talk, 0, nil))
      else
        push_talk_script(session, character, talk.npc_id)
      end
    end
  end

  defp push_talk_script(session, character, npc_id) do
    case npc_script_state(character, npc_id) do
      nil ->
        push(session, Packets.NpcTalk.close())

      state ->
        start_dialogue(character.id, npc_id, 0, @type_talk, state)
        push(session, Packets.NpcTalk.continue(@type_talk, 0, state))
    end
  end

  defp continue_quest(session, character_id, quest_id, state) do
    start_dialogue(character_id, quest_id, quest_id, @type_quest, state)
    push(session, Packets.NpcTalk.continue(@type_quest, quest_id, state))
  end

  # remembers which page of which script state is on screen so the next
  # Continue can walk from it
  defp start_dialogue(character_id, script_id, quest_id, talk_type, state) do
    Managers.Character.call(
      character_id,
      {:set_npc_talk,
       %{
         mode: :dialogue,
         script_id: script_id,
         quest_id: quest_id,
         talk_type: talk_type,
         state_id: state.id,
         index: 0
       }}
    )
  end

  # Quest: a quest was picked from the npc quest list
  defp handle_quest(packet, session) do
    {quest_id, packet} = get_int(packet)
    {_state, _packet} = get_short(packet)

    with {:ok, character} <- Managers.Character.lookup(session.character_id),
         {^quest_id, state} <- first_quest_state(character, [quest_id]) do
      continue_quest(session, session.character_id, quest_id, state)
    else
      _ -> push(session, Packets.NpcTalk.close())
    end
  end

  # Finds the first quest that has a usable script state for the character's
  # progression on it; nil when there are no quests (plain npc talk) or no
  # matching script state. Accepts both metadata maps (quest list) and raw
  # quest ids (quest-pick flow).
  defp first_quest_state(_character, []), do: nil

  defp first_quest_state(character, quests) do
    Enum.find_value(quests, fn quest ->
      quest_id = if is_map(quest), do: quest[:id], else: quest

      with {:ok, bounds} <- selection_bounds(character, quest_id),
           script when not is_nil(script) <- Storage.Scripts.get_meta(quest_id),
           state when not is_nil(state) <- quest_state(script, bounds) do
        {quest_id, state}
      else
        _ -> nil
      end
    end)
  end

  defp selection_bounds(character, quest_id) do
    case Managers.Quest.get_quest(character.id, quest_id) do
      %{state: :started} = quest ->
        if Managers.Quest.Conditions.all_met?(quest) do
          {:ok, @complete_bounds}
        else
          {:ok, @progress_bounds}
        end

      _ ->
        case Storage.Quests.get_meta(quest_id) do
          %{} -> {:ok, @accept_bounds}
          _ -> :error
        end
    end
  end

  defp quest_state(script, {min_id, max_id}) do
    Storage.Scripts.quest_state(script, min_id, max_id)
  end

  defp npc_script_state(character, npc_id) do
    script = Storage.Scripts.get_meta(npc_id)
    states = Storage.Scripts.states_of_type(script, :script)

    # pick states are the talk's entry points: one of those the character is
    # eligible for opens at random; the others are only reached through a
    # distractor's goto
    case Enum.filter(states, & &1.pick) do
      [] ->
        List.first(states)

      picks ->
        picks
        |> Enum.filter(eligible(script, character))
        |> Enum.take_random(1)
        |> List.first()
    end
  end

  # the states of a script the character's quests, job, level, items and
  # other standing let it see
  defp eligible(script, character), do: &ScriptConditions.met?(script, &1.id, character)

  defp band(a, b), do: Bitwise.band(a, b)

  defp npc_select_state(npc_id) do
    npc_id
    |> Storage.Scripts.get_meta()
    |> Storage.Scripts.states_of_type(:select)
    |> List.first()
  end

  defp available_quests(quests) when is_map(quests),
    do: quests |> Map.values() |> Enum.sort_by(& &1.id)

  defp available_quests(quests) when is_list(quests), do: Enum.sort_by(quests, & &1.id)
end
