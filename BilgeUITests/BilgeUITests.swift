import BilgeCore
import XCTest

/// Uygulamayı gerçek bir oyuncu gibi baştan sona dolaşır ve her ekranın görüntüsünü alır.
final class BilgeUITests: XCTestCase {
    private var app: XCUIApplication!

    /// Doğru yanıtları bilmek için oyunla aynı kelime dosyası okunur.
    private static let bank: WordBank = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Bilge/Resources/temel.json")
        return WordBank(packs: [try! ContentPack.decode(Data(contentsOf: url))])
    }()

    override func setUp() { continueAfterFailure = false }

    private func launch(theme: String = "dark", extra: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-klasik", "YES", "-egitimBitti", "YES", "-tema", theme, "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 30))
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func scrollTo(_ target: XCUIElement) {
        for _ in 0..<4 where !target.isHittable { app.swipeUp() }
    }

    private func open(_ mode: GameMode, start: Bool = false) {
        scrollTo(app.buttons["mod-\(mode.rawValue)"])
        app.buttons["mod-\(mode.rawValue)"].tap()
        if start {
            XCTAssertTrue(app.buttons["basla"].waitForExistence(timeout: 5))
            app.buttons["basla"].tap()
        }
    }

    private func expectResult(_ name: String) {
        XCTAssertTrue(element("sonuc-puan").waitForExistence(timeout: 12))
        Thread.sleep(forTimeInterval: 1.5)
        shot(name)
        app.buttons["sonuc-kapat"].tap()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 5))
    }

    /// Üç boyutlu dünya: açılış, ana ekran, bir oyun, ayarlar ve klasik oyunlara geçiş.
    func testWorld() {
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-egitimBitti", "YES", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        let stage = app.staticTexts["dunya-durum"], web = app.webViews.firstMatch
        func wait(_ name: String, _ time: TimeInterval) {
            let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", name), object: stage)
            XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: time), .completed, "Beklenen: \(name), görünen: \(stage.label)")
        }
        // Alt menüdeki düğmelerin adına rozet sayısı da eklenir.
        func nav(_ name: String) -> XCUIElement { web.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch }
        wait("hazir", 40)
        Thread.sleep(forTimeInterval: 2)
        shot("40-dunya-kapi")
        web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).tap()
        Thread.sleep(forTimeInterval: 7)
        shot("41-dunya-film")
        // "Geç" düğmesinin yeri: film o sırada biterse dokunuş boşa gider, test düşmez.
        web.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.915)).tap()
        wait("dunya", 150)
        Thread.sleep(forTimeInterval: 3)
        shot("42-dunya-odul")
        if web.buttons["ÖDÜLÜ AL"].exists { web.buttons["ÖDÜLÜ AL"].tap() }
        Thread.sleep(forTimeInterval: 3)
        shot("43-dunya")
        web.buttons["Sonraki"].tap()
        Thread.sleep(forTimeInterval: 4)
        shot("44-dunya-dev")
        nav("Çanta").tap()
        Thread.sleep(forTimeInterval: 3)
        shot("45-dunya-canta")
        web.buttons["KAPAT"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 2)
        nav("Oyunlar").tap()
        Thread.sleep(forTimeInterval: 2)
        nav("MÜHÜRLÜ KAPI").tap()
        Thread.sleep(forTimeInterval: 4)
        web.buttons["ÇÖZ"].firstMatch.tap()
        XCTAssertTrue(web.buttons["Oyundan çık"].waitForExistence(timeout: 30))
        Thread.sleep(forTimeInterval: 6)
        shot("48-dunya-kapi-oyunu")
        web.buttons["Oyundan çık"].tap()
        XCTAssertTrue(web.buttons["Ayarlar"].waitForExistence(timeout: 30))
        Thread.sleep(forTimeInterval: 5)
        web.buttons["Ayarlar"].tap()
        XCTAssertTrue(app.buttons["klasik"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        shot("46-dunya-ayarlar")
        app.buttons["klasik"].tap()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 15))
        shot("47-klasik")
        app.buttons["dunyaya-don"].firstMatch.tap()
        XCTAssertTrue(nav("Çanta").waitForExistence(timeout: 15))
        XCTAssertFalse(stage.label.hasPrefix("hata"), stage.label)
    }

    func testWheel() throws {
        launch()
        shot("01-ana-ekran")
        open(.wheel)
        let puzzle = try XCTUnwrap(WheelGenerator(bank: Self.bank).puzzle(level: 1))
        XCTAssertTrue(element("harf-0").waitForExistence(timeout: 5))
        for (n, word) in puzzle.targets.enumerated() {
            var left = Array(puzzle.letters.enumerated())
            let path = try word.map { letter -> Int in left.remove(at: try XCTUnwrap(left.firstIndex { $0.element == letter })).offset }
            if n == 0 {
                // Parmak kaydırma: iki harf seçilip bırakılınca gönderilir ve kısa olduğu için uyarı verir.
                element("harf-\(path[0])").press(forDuration: 0.05, thenDragTo: element("harf-\(path[1])"))
                XCTAssertTrue(app.staticTexts["En az üç harf birleştir."].waitForExistence(timeout: 3))
            }
            for i in path { element("harf-\(i)").tap() }
            if n == puzzle.targets.count - 1 { shot("02-harf-cemberi") }
            app.buttons["gonder"].tap()
        }
        expectResult("03-cember-sonuc")
        shot("04-ana-ekran-ilerlemis")
    }

    func testHidden() throws {
        launch()
        open(.hidden)
        let answer = try XCTUnwrap(HiddenGenerator(bank: Self.bank).daily(DayKey(Date()))).answer
        XCTAssertTrue(app.buttons["tahmin"].waitForExistence(timeout: 5))
        for guess in ["kalem", "bahar", answer] {
            guess.forEach { app.buttons["tus-\($0)"].tap() }
            if guess == answer { shot("05-gizli-kelime") }
            app.buttons["tahmin"].tap()
            if element("sonuc-puan").exists { break }
        }
        expectResult("06-gizli-sonuc")
    }

    func testQuiz() {
        launch()
        scrollTo(app.buttons["mod-quiz"])
        app.buttons["mod-quiz"].tap()
        XCTAssertTrue(app.buttons["basla"].waitForExistence(timeout: 5))
        shot("07-bilgi-turu-baslangic")
        app.buttons["basla"].tap()
        for i in 0..<QuizGenerator.questionCount {
            XCTAssertTrue(app.buttons["sik-0"].waitForExistence(timeout: 5))
            if i == 0 { shot("08-bilgi-turu-soru") }
            app.buttons["sik-0"].tap()
            XCTAssertTrue(app.buttons["siradaki"].waitForExistence(timeout: 5))
            if i == 1 { shot("09-bilgi-turu-yanit") }
            app.buttons["siradaki"].tap()
        }
        expectResult("10-bilgi-sonuc")
    }

    func testChain() {
        launch(extra: ["-sureli", "NO"])
        open(.chain, start: true)
        let field = app.textFields["kelime-alani"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let keyboardTip = app.buttons["Continue"]
        if keyboardTip.waitForExistence(timeout: 2) { keyboardTip.tap() }
        for _ in 0..<3 {
            app.buttons["ipucu"].tap()
            app.buttons["zincir-gonder"].tap()
            Thread.sleep(forTimeInterval: 1.5)
        }
        shot("11-kelime-zinciri")
        app.buttons["zincir-bitir"].tap()
        expectResult("12-zincir-sonuc")
    }

    func testMatch() throws {
        launch()
        open(.match, start: true)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'sol-'")).firstMatch.waitForExistence(timeout: 5))
        func words(_ side: String) -> [String] {
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", side)).allElementsBoundByIndex.map { String($0.identifier.dropFirst(side.count)) }
        }
        let right = Set(words("sag-"))
        for (n, word) in words("sol-").enumerated() {
            let pair = try XCTUnwrap(Self.bank.synonyms.first { $0.a == word && right.contains($0.b) })
            app.buttons["sol-\(word)"].tap()
            if n == 3 { shot("13-eslestirme") }
            app.buttons["sag-\(pair.b)"].tap()
        }
        expectResult("14-eslestirme-sonuc")
    }

    func testTabsAndUpdate() {
        launch()
        app.tabBars.buttons["Görevler"].tap()
        XCTAssertTrue(app.staticTexts["Bugün"].waitForExistence(timeout: 5))
        shot("15-gorevler")
        app.tabBars.buttons["Gelişim"].tap()
        shot("16-gelisim")
        app.tabBars.buttons["Ayarlar"].tap()
        shot("17-ayarlar")
        // Gerçek sunucudan paket bulma, indirme ve kurma
        element("guncelleme").tap()
        XCTAssertTrue(app.buttons["indir-gok-deniz"].waitForExistence(timeout: 30))
        shot("18-paketler")
        app.buttons["indir-gok-deniz"].tap()
        XCTAssertTrue(app.buttons["indir-gok-deniz"].waitForNonExistence(timeout: 30))
        if app.buttons["hepsini-indir"].exists {
            app.buttons["hepsini-indir"].tap()
            XCTAssertTrue(app.buttons["Güncellemeleri Kontrol Et"].waitForExistence(timeout: 90))
        }
        Thread.sleep(forTimeInterval: 2.5)
        shot("19-paketler-yuklendi")
        // İndirilen konuyla oynama
        app.tabBars.buttons["Oyna"].tap()
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Konular"].waitForExistence(timeout: 5))
        shot("26-konular")
        let topic = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'ana-konu-'")).firstMatch
        topic.tap()
        XCTAssertTrue(app.buttons["basla"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("27-konu-secili")
        app.buttons["basla"].tap()
        XCTAssertTrue(app.buttons["sik-0"].waitForExistence(timeout: 5))
    }

    func testTutorial() {
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-klasik", "YES", "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        app.launch()
        let next = app.buttons["egitim-devam"]
        XCTAssertTrue(next.waitForExistence(timeout: 30))
        Thread.sleep(forTimeInterval: 1)
        shot("28-egitim-hosgeldin")
        next.tap()
        XCTAssertTrue(element("harf-0").waitForExistence(timeout: 5))
        XCTAssertFalse(next.isEnabled, "Kelime yazılmadan geçilmemeli")
        shot("29-egitim-cember")
        for i in 0..<3 { element("harf-\(i)").tap() }
        XCTAssertTrue(app.staticTexts["İşte bu!"].waitForExistence(timeout: 5))
        next.tap()
        XCTAssertTrue(app.buttons["egitim-yanlis"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 2.5)
        shot("30-egitim-renkler")
        app.buttons["egitim-yanlis"].tap()
        XCTAssertFalse(next.isEnabled)
        app.buttons["egitim-dogru"].tap()
        next.tap()
        XCTAssertTrue(app.buttons["egitim-ipucu"].waitForExistence(timeout: 5))
        app.buttons["egitim-ipucu"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("31-egitim-ipucu")
        next.tap()
        XCTAssertTrue(app.staticTexts["Sekiz oyun seni bekliyor"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("32-egitim-modlar")
        next.tap()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 5))
    }

    func testBattle() {
        launch()
        open(.battle)
        XCTAssertTrue(app.buttons["durak-1"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["durak-2"].isEnabled, "Sıradaki durak kazanılmadan açılmamalı")
        Thread.sleep(forTimeInterval: 1)
        shot("35-sefer-haritasi")
        app.buttons["basla"].tap()
        XCTAssertTrue(app.buttons["vur"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("36-savas")
        for turn in 0..<14 {
            guard app.buttons["savas-harf-0"].exists else { break } // savaş bitti
            // Ekrandaki harflerle yazılabilen en uzun kelimeyi kur.
            let tiles = (0..<12).map { app.buttons["savas-harf-\($0)"] }
            var open: [(Int, Character)] = []
            for (i, t) in tiles.enumerated() where t.isEnabled {
                if t.label.count == 1, let c = Turkish.lower(t.label).first { open.append((i, c)) }
            }
            let words = Self.bank.entries(formableFrom: String(open.map(\.1))).map(\.text).filter { (3...6).contains($0.count) }
            guard let word = words.max(by: { ($0.count, $1) < ($1.count, $0) }) else { app.buttons["harf-yenile"].tap(); Thread.sleep(forTimeInterval: 2); continue }
            for letter in word { tiles[open.remove(at: open.firstIndex { $0.1 == letter }!).0].tap() }
            if turn == 0 { shot("37-savas-kelime") }
            app.buttons["vur"].tap()
            if turn == 0 { shot("38-savas-vurus") }
            if element("sonuc-puan").waitForExistence(timeout: 4) { break }
        }
        XCTAssertTrue(element("sonuc-puan").waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 1.5)
        shot("39-savas-sonuc")
        app.buttons["sonuc-kapat"].tap()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 5))
    }

    func testSearch() {
        launch()
        open(.search, start: true)
        let chip = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'av-'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        let word = String(chip.identifier.dropFirst(3))
        var letters = [String: String]()
        for cell in app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'hucre-'")).allElementsBoundByIndex { letters[cell.identifier] = Turkish.lower(cell.label) }
        search: for r in 0..<8 {
            for c in 0..<8 {
                for (dr, dc) in [(0, 1), (1, 0)] {
                    let path = (0..<word.count).map { "hucre-\(r + dr * $0)-\(c + dc * $0)" }
                    guard path.compactMap({ letters[$0] }).joined() == word else { continue }
                    element(path[0]).press(forDuration: 0.05, thenDragTo: element(path[path.count - 1]))
                    break search
                }
            }
        }
        XCTAssertTrue(element("av-anlam").waitForExistence(timeout: 5), "Bulunan kelimenin anlamı görünmeli")
        shot("40-kelime-avi")
        for _ in 0..<5 { app.buttons["ipucu"].tap(); Thread.sleep(forTimeInterval: 0.3) }
        expectResult("41-av-sonuc")
    }

    func testLightningAndNotebook() {
        launch(extra: ["-sureli", "NO"])
        open(.lightning, start: true)
        XCTAssertTrue(app.buttons["simsek-dogru"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("42-simsek")
        for i in 0..<20 {
            app.buttons["simsek-dogru"].tap()
            if i == 5 { Thread.sleep(forTimeInterval: 0.6); shot("43-simsek-yanit") }
        }
        expectResult("44-simsek-sonuc")
        app.swipeDown()
        scrollTo(app.buttons["defter"])
        app.buttons["defter"].tap()
        XCTAssertTrue(app.buttons["defter-kapat"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Bugünlük tekrar yok"].exists, "Yanlışlar deftere yazılmalı, ertesi gün sorulmalı")
        shot("45-defter")
        app.buttons["defter-kapat"].tap()
    }

    func testWardrobe() {
        launch()
        app.buttons["kahraman"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        shot("46-kahraman-sozu")
        app.buttons["kusam"].tap()
        XCTAssertTrue(app.buttons["kahraman-hatun"].waitForExistence(timeout: 5))
        shot("47-kusam")
        app.buttons["kahraman-hatun"].tap()
        app.buttons["kusam-altin"].tap()
        Thread.sleep(forTimeInterval: 0.6)
        shot("48-kusam-hatun")
        app.buttons["kusam-kapat"].tap()
        Thread.sleep(forTimeInterval: 1)
        shot("49-ana-ekran-hatun")
    }

    func testReleaseSheet() {
        launch(extra: ["-sahteSurum", "9.9.9"])
        XCTAssertTrue(app.buttons["yeni-surum"].waitForExistence(timeout: 10))
        shot("33-yeni-surum-ana-ekran")
        app.buttons["yeni-surum"].tap()
        XCTAssertTrue(app.buttons["surum-kur"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        shot("34-yeni-surum")
        app.buttons["surum-sonra"].tap()
    }

    func testLightThemeAndLeavingARound() {
        launch(theme: "light")
        shot("20-acik-ana-ekran")
        open(.wheel)
        XCTAssertTrue(element("harf-0").waitForExistence(timeout: 5))
        app.buttons["ipucu"].tap()
        element("harf-0").tap()
        element("harf-1").tap()
        shot("21-koyu-cember")
        app.buttons["kapat"].tap()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 5), "Çember yarım bırakılınca sorulmamalı, bölüm saklanmalı")
        open(.hidden)
        "kabak".forEach { app.buttons["tus-\($0)"].tap() }
        app.buttons["tahmin"].tap()
        shot("22-koyu-gizli-kelime")
        app.buttons["kapat"].tap()
        open(.quiz, start: true)
        XCTAssertTrue(app.buttons["sik-0"].waitForExistence(timeout: 5))
        shot("23-koyu-bilgi")
        app.buttons["kapat"].tap()
        XCTAssertTrue(app.buttons["Çık"].waitForExistence(timeout: 5), "Yarım turdan çıkarken sorulmalı")
        app.buttons["Çık"].tap()
        XCTAssertTrue(app.buttons["mod-battle"].waitForExistence(timeout: 5))
    }

    func testLargeTextStaysUsable() {
        launch(extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        shot("24-buyuk-yazi-ana-ekran")
        open(.quiz, start: true)
        XCTAssertTrue(app.buttons["sik-0"].waitForExistence(timeout: 5))
        shot("25-buyuk-yazi-soru")
    }
}
