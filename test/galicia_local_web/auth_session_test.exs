defmodule GaliciaLocalWeb.AuthSessionTest do
  @moduledoc """
  Guards the sign-in flows against dependency upgrades: a session must work
  after signing in, and must stop working once it is signed out.
  """
  use GaliciaLocalWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias AshAuthentication.{Info, Strategy}
  alias GaliciaLocal.Accounts.User

  @password "correct-horse-battery"

  setup do
    user =
      Ash.Seed.seed!(User, %{
        email: "owner#{System.unique_integer([:positive])}@example.org",
        hashed_password: Bcrypt.hash_pwd_salt(@password),
        confirmed_at: DateTime.utc_now()
      })

    %{user: user}
  end

  defp sign_in(conn, user) do
    post(conn, ~p"/auth/user/password/sign_in", %{
      "user" => %{"email" => to_string(user.email), "password" => @password}
    })
  end

  defp signed_in?(conn), do: not is_nil(get(conn, ~p"/about").assigns[:current_user])

  test "password sign-in gives a session that survives the next request", %{
    conn: conn,
    user: user
  } do
    conn = sign_in(conn, user)
    assert redirected_to(conn) == ~p"/"
    assert signed_in?(recycle(conn))
  end

  test "a wrong password does not sign in", %{conn: conn, user: user} do
    conn =
      post(conn, ~p"/auth/user/password/sign_in", %{
        "user" => %{"email" => to_string(user.email), "password" => "wrong-password"}
      })

    refute signed_in?(recycle(conn))
  end

  test "a copied session cookie is refused after signing out", %{conn: conn, user: user} do
    conn = sign_in(conn, user)
    stolen = recycle(conn)
    assert signed_in?(stolen)

    conn |> recycle() |> delete(~p"/sign-out")
    refute signed_in?(stolen)
  end

  test "a magic link signs in once and cannot be replayed", %{conn: conn, user: user} do
    strategy = Info.strategy!(User, :magic_link)
    {:ok, token} = AshAuthentication.Strategy.MagicLink.request_token_for(strategy, user)

    first = post(conn, ~p"/auth/user/magic_link", %{"token" => token})
    assert signed_in?(recycle(first))

    replay = post(build_conn(), ~p"/auth/user/magic_link", %{"token" => token})
    refute signed_in?(recycle(replay))
  end

  test "a visitor without admin rights cannot open the admin area", %{conn: conn, user: user} do
    assert {:error, {:redirect, _}} = live(conn, ~p"/admin")
    conn = sign_in(conn, user)
    assert {:error, {:redirect, _}} = conn |> recycle() |> live(~p"/admin")
  end

  test "an admin can open the admin area", %{conn: conn, user: user} do
    user = Ash.Seed.update!(user, %{is_admin: true})
    conn = sign_in(conn, user)
    assert {:ok, _view, _html} = conn |> recycle() |> live(~p"/admin")
  end

  test "the password strategy does not offer registration" do
    strategy = Info.strategy!(User, :password)
    refute :register in Strategy.phases(strategy)
  end
end
