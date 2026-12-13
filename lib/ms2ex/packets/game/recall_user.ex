defmodule Ms2ex.Packets.RecallUser do
  @behaviour Ms2ex.Packets.Spec

  import Ms2ex.Packets.PacketWriter

  @commands %{request: 0x4, progress: 0x5, summoned: 0x6, notice: 0x7}

  # A summon request the client shows as a modal box: "{caster} wants to
  # summon you to their location", with accept/decline buttons; the box
  # closes itself after roughly twenty seconds. `type` is 0 for party
  # summons. The member's reply echoes `request_id` — and the reply carries
  # no type byte of its own, so the request id also carries the owner: a
  # non-negative id is a party request, a negative one a guild request, and
  # each answer routes to exactly one manager.
  def new_request_id(:party), do: Bitwise.band(Ms2ex.generate_int(), 0x7FFF_FFFF)
  def new_request_id(:guild), do: Bitwise.bnot(Bitwise.band(Ms2ex.generate_int(), 0x7FFF_FFFF))

  def request_owner(request_id) when is_integer(request_id) and request_id < 0, do: :guild
  def request_owner(request_id) when is_integer(request_id), do: :party

  def request(type, caster_name, request_id) do
    __MODULE__
    |> build()
    |> put_byte(@commands[:request])
    |> put_byte(type)
    |> put_ustring(caster_name)
    |> put_int(request_id)
  end

  # The caster's progress lines, one per member: a request went out to them
  # (1) or they accepted and were summoned (0).
  def request_sent(member_name), do: progress(member_name, 1)
  def member_summoned(member_name), do: progress(member_name, 0)

  defp progress(member_name, result) do
    __MODULE__
    |> build()
    |> put_byte(@commands[:progress])
    |> put_ustring(member_name)
    |> put_byte(result)
  end

  # The accepting member's line as the pull starts.
  def being_summoned(caster_name) do
    __MODULE__
    |> build()
    |> put_byte(@commands[:summoned])
    |> put_ustring(caster_name)
  end

  # The caster's refusal lines: the member denied the request (0), cannot
  # be summoned right now (2 — unanswered when the request expired), or is
  # already answering another summon (4).
  def member_denied(member_name), do: notice(member_name, 0)
  def member_unavailable(member_name), do: notice(member_name, 2)
  def member_busy(member_name), do: notice(member_name, 4)

  defp notice(member_name, result) do
    __MODULE__
    |> build()
    |> put_byte(@commands[:notice])
    |> put_ustring(member_name)
    |> put_byte(result)
  end

  @impl true
  def commands, do: @commands

  @impl true
  def spec(0x4) do
    [
      type: :byte,
      caster_name: :ustring,
      request_id: :int
    ]
  end

  def spec(0x5) do
    [
      member_name: :ustring,
      result: :byte
    ]
  end

  def spec(0x6) do
    [
      caster_name: :ustring
    ]
  end

  def spec(0x7) do
    [
      member_name: :ustring,
      result: :byte
    ]
  end
end
