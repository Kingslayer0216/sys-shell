pragma Singleton
import QtQuick
import Quickshell

// Every Japanese label in the shell, as kanji and as katakana.
// Theme.labelStyle picks which one shows:
//   "kanji"    作業 目標 電源        (the default look)
//   "katakana" ワーク ターゲット パワー
//   "mix"      katakana where it's short (3 characters or less), kanji where katakana gets long
//   "off"      no Japanese at all
// Use: KanjiLabel { text: Labels.get("power") }   or   text: Labels.title("POWER", "power")
Singleton
{
    readonly property string style: Theme.labelStyle

    //  key:         [kanji,    katakana]
    readonly property var words: ({
        // --- Bar ---
        work:        ["作業",   "ワーク"],
        target:      ["目標",   "ターゲット"],
        music:       ["音楽",   "ミュージック"],
        capture:     ["撮影",   "カメラ"],
        cpu:         ["処理",   "シーピーユー"],
        mem:         ["記憶",   "メモリ"],
        gpu:         ["映像",   "グラフィック"],
        net:         ["通信",   "ネット"],
        power:       ["電源",   "パワー"],
        volume:      ["音量",   "ボリューム"],
        status:      ["状態",   "ステータス"],
        clock:       ["時刻",   "クロック"],
        shutdown:    ["終了",   "オフ"],

        // --- Panels ---
        monitor:     ["監視",   "モニター"],
        brightness:  ["輝度",   "ブライト"],
        mute:        ["消音",   "ミュート"],
        output:      ["出力",   "アウトプット"],
        wireless:    ["無線",   "ワイヤレス"],
        wifi:        ["電波",   "ワイファイ"],
        found:       ["発見",   "スキャン"],
        calendar:    ["暦",     "カレンダー"],
        week:        ["週",     "ウィーク"],
        dashboard:   ["総覧",   "ダッシュ"],
        home:        ["概要",   "ホーム"],
        focus:       ["集中",   "フォーカス"],
        wall:        ["壁紙",   "ウォール"],
        system:      ["系統",   "システム"],
        commits:     ["記録",   "ログ"],
        events:      ["予定",   "イベント"],
        launch:      ["起動",   "ランチャー"],
        notify:      ["通知",   "アラート"],
        warning:     ["警告",   "ワーニング"],

        // --- Power menu and lock ---
        lock:        ["施錠",   "ロック"],
        suspend:     ["休止",   "スリープ"],
        logout:      ["退出",   "ログアウト"],
        reboot:      ["再起動", "リブート"],
        poweroff:    ["停止",   "シャットダウン"],
        denied:      ["拒否",   "エラー"],

        // --- Questions (Prompt window titles) ---
        pin:         ["暗証",   "ピン"],
        password:    ["暗号",   "パスワード"],
        confirm:     ["照合",   "チェック"],
        allow:       ["許可",   "アクセス"],
        display:     ["表示",   "ディスプレイ"],
        delete:      ["削除",   "デリート"],

        // --- Settings ---
        settings:    ["設定",   "セッティング"]
    })

    // The label for a key in the current style ("" when off, or for an unknown key)
    function get(key)
    {
        const w = words[key]
        if (!w || style === "off") return ""
        if (style === "katakana") return w[1]
        if (style === "mix") return w[1].length <= 3 ? w[1] : w[0]
        return w[0]
    }

    // "POWER // 電源", or just "POWER" when off
    function title(name, key)
    {
        const word = get(key)
        return word === "" ? name : name + " // " + word
    }
}
