require "application_system_test_case"

class ItemsTest < ApplicationSystemTestCase
  test "registering a found item shows the matching lost item" do
    visit root_path
    click_link "「拾いました」を登録"
    fill_in "品名", with: "青い折りたたみ傘"
    select "傘", from: "種類"
    fill_in "場所", with: "図書館 2階"
    fill_in "特徴", with: "持ち手に白いテープ"
    attach_file "写真", Rails.root.join("test/fixtures/files/photo.png")
    click_button "登録する"

    assert_text "登録しました"
    within "#matches" do
      assert_text items(:umbrella_lost).title
    end
  end

  test "searching by keyword" do
    visit root_path
    fill_in "q", with: "自転車"
    click_button "検索"

    assert_text "自転車の鍵"
    assert_no_text items(:umbrella_lost).title
  end

  test "marking an item as resolved" do
    visit new_item_path(kind: "lost")
    fill_in "品名", with: "緑の筆箱"
    select "文房具", from: "種類"
    fill_in "場所", with: "教室 2-1"
    click_button "登録する"
    accept_confirm { click_button "解決済みにする" }

    assert_text "解決済みにしました"
    assert_no_button "解決済みにする"
  end
end
