defmodule GaliciaLocalWeb.PageControllerTest do
  use GaliciaLocalWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "StartLocal"
  end
end
