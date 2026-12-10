import Foundation
import VniCore

var failures = 0

func check(_ keys: String, _ expected: String, file: String = #file, line: Int = #line) {
    let e = VniEngine()
    var out = ""
    // Mỗi phím cách nhau 1 giây để không bị coi là bấm lặp nhanh.
    for (i, k) in keys.enumerated() { out = e.feed(k, at: Double(i)) }
    if out != expected {
        failures += 1
        print("FAIL \(keys): got \"\(out)\" expected \"\(expected)\"")
    }
}

// Phím dấu bấm lặp nhanh bị bỏ qua; bấm lại sau khoảng đủ dài vẫn bỏ dấu như cũ.
func checkTimed(_ presses: [(Character, TimeInterval)], _ expected: String) {
    let e = VniEngine()
    var out = ""
    for (k, t) in presses { out = e.feed(k, at: t) }
    if out != expected {
        failures += 1
        print("FAIL timed: got \"\(out)\" expected \"\(expected)\"")
    }
}
let vayPresses: [(Character, TimeInterval)] = [("v", 0), ("a", 0.1), ("6", 0.2), ("y", 0.3), ("5", 0.4)]
checkTimed(vayPresses + [("5", 0.5)], "vậy")                      // "va6y55" gõ nhanh: 5 thừa bị bỏ qua
checkTimed(vayPresses + [("5", 1.5)], "vây5")                     // bấm lại sau 1.1 giây: vẫn bỏ dấu, in 5
checkTimed([("a", 0), ("1", 0.1), ("1", 0.2), ("1", 0.3)], "á")   // bấm 1 ba lần nhanh: giữ dấu sắc
checkTimed([("a", 0), ("1", 0.1), ("1", 1.0)], "a1")              // hai lần cách nhau 0.9 giây: vẫn bỏ dấu

// Dấu thanh
check("a1", "á"); check("a2", "à"); check("a3", "ả"); check("a4", "ã"); check("a5", "ạ")
// Số 0 luôn giữ nguyên, không bỏ dấu
check("co0", "co0"); check("a50", "ạ0"); check("10", "10"); check("co10", "có0")
// Dấu phụ
check("a6", "â"); check("e6", "ê"); check("o6", "ô"); check("o7", "ơ"); check("u7", "ư")
check("a8", "ă"); check("d9", "đ")
// Từ
check("viet65", "việt"); check("chao2", "chào"); check("duong7", "dương")
check("nguoi72", "người"); check("hie65n", "hiện"); check("hien1", "hién"); check("tuy1", "túy")
check("quan1", "quán"); check("gia1", "giá")
check("co1", "có")
// Dấu móc theo cụm nguyên âm: ưu, ươ, ươu
check("cuu71", "cứu"); check("cu7u1", "cứu"); check("huu7", "hưu"); check("luu7", "lưu")
check("ruou75", "rượu"); check("nuo7c1", "nước"); check("u7o7", "ươ"); check("quo7", "quơ")
check("duong77", "duong7"); check("o77", "o7"); check("bo7", "bơ")
// Từ không phải tiếng Việt: giữ nguyên phím đã gõ
check("melbourne1", "melbourne1"); check("me2lbourne1", "me2lbourne1"); check("hello2", "hello2")
check("facebook1", "facebook1"); check("windows6", "windows6"); check("street1", "street1")
check("iphone7", "iphone7"); check("zalo1", "zalo1")
// Từ tiếng Việt vẫn gõ bình thường
check("nguye6n4", "nguyễn"); check("khuya1", "khuýa"); check("quye6n2", "quyền"); check("xoong", "xoong")
check("gi2", "gì"); check("gio72", "giờ"); check("ngoa8n2", "ngoằn"); check("pho73", "phở"); check("d9i", "đi")
check("tru7o7ng2", "trường"); check("nghie6ng1", "nghiếng"); check("yeu6", "yêu"); check("ye6u1", "yếu")
// Số giữ nguyên
check("2024", "2024"); check("a11", "a1")
// Hoa
check("A1", "Á"); check("D9", "Đ")

func checkTelex(_ keys: String, _ expected: String) {
    let engine = VniEngine()
    engine.inputMethod = .telex
    for key in keys { engine.feed(key) }
    if engine.current != expected {
        failures += 1
        print("FAIL Telex \(keys): got \"\(engine.current)\" expected \"\(expected)\"")
    }
}
checkTelex("cos", "có"); checkTelex("chaoF", "chào")
checkTelex("tieengs", "tiếng"); checkTelex("ddawng", "đăng")
checkTelex("nguowif", "người"); checkTelex("Vieetj", "Việt")
checkTelex("aaf", "ầ"); checkTelex("aw", "ă"); checkTelex("ow", "ơ")
checkTelex("uw", "ư"); checkTelex("ass", "as"); checkTelex("aww", "aw")
checkTelex("aa", "â"); checkTelex("aaz", "a"); checkTelex("2024", "2024")
checkTelex("cuuws", "cứu"); checkTelex("cuwus", "cứu"); checkTelex("ruouwj", "rượu")
checkTelex("quawng", "quăng"); checkTelex("owf", "ờ")

let changeMethod = VniEngine()
changeMethod.feed("a")
changeMethod.inputMethod = .telex
assert(changeMethod.current.isEmpty)
changeMethod.feed("a"); changeMethod.feed("s")
assert(changeMethod.current == "á")

// Tổ hợp modifier chỉ kích hoạt một lần khi nhả, không chiếm phím tắt có chữ.
func checkShortcut(_ shortcut: ToggleShortcut, _ states: [ModifierKeys], expected: Int,
                   cancelAt: Int? = nil) {
    var detector = ModifierShortcutDetector()
    var count = 0
    for (index, state) in states.enumerated() {
        if index == cancelAt { detector.cancel() }
        if detector.update(state, shortcut: shortcut) { count += 1 }
    }
    if count != expected {
        failures += 1
        print("FAIL shortcut \(shortcut): got \(count), expected \(expected)")
    }
}
checkShortcut(.controlShift, [.control, [.control, .shift], .control, []], expected: 1)
checkShortcut(.commandShift, [.shift, [.command, .shift], .shift, []], expected: 1)
checkShortcut(.optionShift, [.option, [.option, .shift], .option, []], expected: 1)
checkShortcut(.controlShift, [.control, [.control, .shift], .control, []], expected: 0, cancelAt: 2)
checkShortcut(.controlShift, [.control, [.control, .shift], [.control, .shift, .command], .control, []], expected: 0)
checkShortcut(.none, [.control, [.control, .shift], .control, []], expected: 0)

// Xóa lùi khi đang giữ nguyên phím
let rawWord = VniEngine()
for k in "mel1" { rawWord.feed(k) }
assert(rawWord.current == "mel1")
rawWord.backspace()
assert(rawWord.current == "mel")
rawWord.feed(" ")
for k in "co1" { rawWord.feed(k) }
assert(rawWord.current == "có")

// Tách từ và xóa
let e = VniEngine()
e.feed("a"); e.feed("1")
assert(e.current == "á")
assert(e.feed(" ") == "")
assert(e.feed("b") == "b")
let b = VniEngine()
for k in "viet65" { b.feed(k) }
b.backspace()
assert(b.current == "việ")

// Chỉ thay phần từ thay đổi, tránh xóa và gõ lại các ký tự đầu.
func checkEdit(_ old: String, _ new: String, deleting: Int, inserting: String) {
    let edit = TextEdit(from: old, to: new)
    if edit.deleteCount != deleting || edit.insertion != inserting ||
        String(old.dropLast(edit.deleteCount)) + edit.insertion != new {
        failures += 1
        print("FAIL edit \(old) → \(new): delete \(edit.deleteCount), insert \(edit.insertion)")
    }
}
checkEdit("co", "có", deleting: 1, inserting: "ó")
checkEdit("viet", "viêt", deleting: 2, inserting: "êt")
checkEdit("viêt", "việt", deleting: 2, inserting: "ệt")
checkEdit("có", "có", deleting: 0, inserting: "")
checkEdit("có", "có1", deleting: 0, inserting: "1")

print(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
if failures != 0 { exit(1) }
