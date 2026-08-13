defmodule SoundboardWeb.SettingsLiveTest do
  use SoundboardWeb.ConnCase
  import Phoenix.LiveViewTest
  alias Soundboard.Accounts.{ApiTokens, User}
  alias Soundboard.Repo

  setup %{conn: conn} do
    {:ok, user} =
      %User{}
      |> User.changeset(%{
        username: "apitok_user_#{System.unique_integer([:positive])}",
        discord_id: Integer.to_string(System.unique_integer([:positive])),
        avatar: "test.jpg"
      })
      |> Repo.insert()

    authed_conn =
      conn
      |> Map.replace!(:secret_key_base, SoundboardWeb.Endpoint.config(:secret_key_base))
      |> init_test_session(%{user_id: user.id})

    %{conn: authed_conn, user: user}
  end

  test "can create and revoke tokens via live view", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/settings")

    view |> element("#settings-tab-api") |> render_click()

    # Create token
    view
    |> element("form[phx-submit=\"create_token\"]")
    |> render_submit(%{"label" => "CI Bot"})

    # Ensure it appears in the table
    html = render(view)
    assert html =~ "CI Bot"

    # Revoke the first token button
    view
    |> element("button", "Revoke")
    |> render_click()

    # Should disappear from the table
    refute has_element?(view, "td", "CI Bot")
  end

  test "shows persisted tokens after reload", %{conn: conn, user: user} do
    {:ok, _raw, _token} = ApiTokens.generate_token(user, %{label: "Saved token"})

    {:ok, view, _html} = live(conn, "/settings")
    view |> element("#settings-tab-api") |> render_click()
    html = render(view)

    # Token label is always visible; raw value is not shown after the creation session
    assert html =~ "Saved token"
    assert html =~ "Token values are shown"
  end

  test "renders one Tailwind theme picker with all theme choices", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/settings")

    assert has_element?(view, "#theme-picker")
    assert has_element?(view, "[data-theme-choice='classic']", "Classic")
    assert has_element?(view, "[data-theme-choice='desk']", "Studio Desk")
    assert has_element?(view, "[data-theme-choice='retro']", "Retro Riso")
  end

  test "shows upload API documentation", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/settings")
    view |> element("#settings-tab-api") |> render_click()
    html = render(view)

    assert html =~ "POST /api/sounds"
    assert html =~ "Upload local file (multipart/form-data)"
    assert html =~ "Upload from URL (JSON)"
    assert html =~ "tags[]"
    assert html =~ "is_join_sound"
    assert html =~ "is_leave_sound"
  end

  test "switches between appearance, API, and YouTube settings", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/settings")

    assert has_element?(view, "#settings-panel-appearance")
    refute has_element?(view, "#settings-panel-youtube")

    view |> element("#settings-tab-youtube") |> render_click()

    assert has_element?(view, "#settings-panel-youtube")
    assert has_element?(view, "#youtube-cookie-input-tabs")
    assert has_element?(view, "#youtube-cookie-tab-paste[aria-selected='true']")
    assert has_element?(view, "#youtube-cookie-paste")
    refute has_element?(view, "form[phx-submit='save_cookies_upload']")

    view |> element("#youtube-cookie-tab-upload") |> render_click()

    assert has_element?(view, "#youtube-cookie-tab-upload[aria-selected='true']")
    assert has_element?(view, "#youtube-cookie-panel-upload")
    assert has_element?(view, "form[phx-submit='save_cookies_upload']")
    refute has_element?(view, "#youtube-cookie-paste")

    view |> element("#youtube-cookie-tab-paste") |> render_click()

    assert has_element?(view, "#youtube-cookie-panel-paste")
    assert has_element?(view, "#youtube-cookie-paste")
  end
end
