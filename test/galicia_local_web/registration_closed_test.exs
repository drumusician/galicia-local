defmodule GaliciaLocalWeb.RegistrationClosedTest do
  use GaliciaLocalWeb.ConnCase, async: false

  import Swoosh.TestAssertions

  alias GaliciaLocal.Accounts.User
  alias GaliciaLocalWeb.RateLimit

  setup do
    :ets.delete_all_objects(RateLimit)
    :ok
  end

  defp user_count, do: User |> Ash.read!(authorize?: false) |> length()

  test "the password registration endpoint creates no user", %{conn: conn} do
    params = %{
      "user" => %{
        "email" => "new@example.com",
        "password" => "password1234",
        "password_confirmation" => "password1234"
      }
    }

    try do
      post(conn, "/auth/user/password/register", params)
    rescue
      Phoenix.Router.NoRouteError -> :ok
    end

    assert user_count() == 0
    assert_no_email_sent()
  end

  test "a magic link for an unknown address sends nothing", %{conn: conn} do
    post(conn, "/auth/user/magic_link/request", %{"user" => %{"email" => "new@example.com"}})

    assert user_count() == 0
    assert_no_email_sent()
  end

  test "a magic link for an existing user is still sent", %{conn: conn} do
    Ash.Seed.seed!(User, %{email: "member@example.com", confirmed_at: DateTime.utc_now()})

    post(conn, "/auth/user/magic_link/request", %{"user" => %{"email" => "member@example.com"}})

    assert_email_sent(to: "member@example.com")
  end

  test "old register links go to sign in, which offers no registration", %{conn: conn} do
    assert redirected_to(get(conn, "/register")) == "/sign-in"

    html = conn |> get("/sign-in") |> html_response(200)
    refute html =~ "/register"
  end
end
