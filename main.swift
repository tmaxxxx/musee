// Tableau — un widget de bureau en verre (Liquid Glass) : un tableau célèbre par jour,
// avec en dessous le titre, l'artiste, la date, le style et l'époque.
// Posé en haut à gauche du bureau (déplaçable en le glissant), sous les fenêtres. Clic = voir le tableau en grand.
// Clic droit : précédent / suivant / du jour, ouvrir au démarrage, quitter.
import Cocoa
import SwiftUI
import ServiceManagement

// MARK: - Données

// image = fichier livré avec l'app (images/…) ; url = image téléchargée au besoin puis gardée en cache
struct Oeuvre: Codable, Hashable {
    let titre, artiste, date, style, epoque, musee: String
    var image: String? = nil
    var url: String? = nil
    var id: String? = nil
    var cle: String { id ?? image ?? titre }
}

let ressources = Bundle.main.resourceURL!
let cache: URL = {
    let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Tableau/images")
    try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
    return u
}()
let oeuvres: [Oeuvre] = {
    guard let d = try? Data(contentsOf: ressources.appendingPathComponent("tableaux.json")),
          let l = try? JSONDecoder().decode([Oeuvre].self, from: d) else { return [] }
    // ordre mélangé une fois pour toutes (graine fixe) : on fait le tour sans revoir le même
    var g = Graine(42)
    return l.shuffled(using: &g)
}()

struct Graine: RandomNumberGenerator {
    var s: UInt64
    init(_ s: UInt64) { self.s = s }
    mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
}

final class Etat: ObservableObject {
    // un tableau par jour : position = n° du jour (+ décalage précédent/suivant, remis à 0 le lendemain)
    static func numeroDuJour() -> Int {
        let cal = Calendar.current
        let ref = cal.date(from: DateComponents(year: 2026, month: 12, day: 14))!
        return cal.dateComponents([.day], from: ref, to: cal.startOfDay(for: Date())).day ?? 0
    }
    var jour = Etat.numeroDuJour()
    @Published var position = Etat.numeroDuJour() { didSet { charger() } }
    func verifierJour() {
        let j = Etat.numeroDuJour()
        if j != jour { jour = j; position = j }
    }
    @Published var image: NSImage? = nil
    @Published var affichee: Oeuvre? = nil   // le tableau affiché (change en même temps que son image)
    var echecs = 0
    var surChargement: (() -> Void)?

    func oeuvre(_ p: Int) -> Oeuvre? {
        guard !oeuvres.isEmpty else { return nil }
        let n = oeuvres.count
        return oeuvres[((p % n) + n) % n]
    }
    var oeuvre: Oeuvre? { oeuvre(position) }

    func fichier(_ o: Oeuvre) -> URL {
        if let i = o.image { return ressources.appendingPathComponent("images/" + i) }
        return cache.appendingPathComponent(o.cle.replacingOccurrences(of: "/", with: "_") + ".jpg")
    }

    // télécharge l'image si besoin (une seule fois), puis rappelle fini(true/false)
    func obtenir(_ o: Oeuvre, _ fini: @escaping (Bool) -> Void) {
        let f = fichier(o)
        if FileManager.default.fileExists(atPath: f.path) { return fini(true) }
        guard let s = o.url, let url = URL(string: s) else { return fini(false) }
        var req = URLRequest(url: url, timeoutInterval: 30)
        req.setValue("PaintingWidget/1.0 (personal desktop widget)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { d, r, _ in
            let ok = (r as? HTTPURLResponse)?.statusCode == 200 && d.flatMap { NSImage(data: $0) } != nil
            if ok { try? d!.write(to: f, options: .atomic) }
            DispatchQueue.main.async { fini(ok) }
        }.resume()
    }

    func charger() {
        guard let o = oeuvre else { return }
        let p = position
        obtenir(o) { [weak self] ok in
            guard let self, self.position == p else { return }
            if ok {
                self.echecs = 0
                withAnimation(.easeInOut(duration: 0.4)) { self.image = NSImage(contentsOf: self.fichier(o)); self.affichee = o }
                self.surChargement?()
                // les deux suivants à l'avance, pour qu'ils soient prêts au prochain déverrouillage
                for k in 1...2 { if let n = self.oeuvre(p + k) { self.obtenir(n) { _ in } } }
            } else if self.echecs < 8 {
                self.echecs += 1
                // pas d'image (hors ligne ou introuvable) : on passe au suivant
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.position += 1 }
            }
        }
    }
}

// MARK: - Vue

let LARGEUR: CGFloat = 280

struct Widget: View {
    @ObservedObject var etat: Etat

    var body: some View {
        Group {
            if let o = etat.affichee, etat.image != nil { carte(o) }
            else { Text("Aucun tableau").padding(30) }
        }
        .frame(width: LARGEUR)
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
        .padding(10)   // marge pour l'ombre du verre
        .environment(\.colorScheme, .dark)
    }

    func carte(_ o: Oeuvre) -> some View {
        let img = etat.image
        let ratio = img.map { $0.size.width / max($0.size.height, 1) } ?? 1
        let largeurImage = LARGEUR - 24
        let hauteur = min(max(largeurImage / ratio, 150), 320)
        return VStack(alignment: .leading, spacing: 0) {
            Group {
                if let img {
                    Image(nsImage: img).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
                } else { Color.black.opacity(0.3) }
            }
            .frame(width: largeurImage, height: hauteur)
            .clipShape(.rect(cornerRadius: 19))
            .overlay(RoundedRectangle(cornerRadius: 19).stroke(.white.opacity(0.12), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.35), radius: 8, y: 4)

            VStack(alignment: .leading, spacing: 5) {
                Text(o.titre)
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text([o.artiste, o.date].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1).minimumScaleFactor(0.8)
                Text([o.style, o.epoque].filter { !$0.isEmpty }.joined(separator: " · ").uppercased())
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.48))
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 6)
            .padding(.top, 13)
            .padding(.bottom, 6)
        }
        .padding(12)
        .help(o.musee.isEmpty ? o.titre : o.musee)
        .id(o)
        .transition(.opacity)
    }
}

// MARK: - Fenêtre

final class Fenetre: NSPanel {
    override var canBecomeKey: Bool { false }
}

final class App: NSObject, NSApplicationDelegate {
    let etat = Etat()
    var fenetre: Fenetre!
    var hote: NSHostingView<Widget>!

    func applicationDidFinishLaunching(_ n: Notification) {
        hote = NSHostingView(rootView: Widget(etat: etat))
        fenetre = Fenetre(contentRect: .init(x: 0, y: 0, width: 300, height: 400),
                          styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        fenetre.isOpaque = false
        fenetre.backgroundColor = .clear
        fenetre.hasShadow = false
        // sur le bureau : au-dessus des icônes, sous toutes les fenêtres, sur tous les espaces
        fenetre.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        fenetre.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        fenetre.contentView = hote
        fenetre.isMovableByWindowBackground = true   // on le glisse où on veut
        NotificationCenter.default.addObserver(self, selector: #selector(deplace), name: NSWindow.didMoveNotification, object: fenetre)
        hote.menu = menu()
        hote.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(voirEnGrand)))
        placer()
        fenetre.orderFront(nil)

        etat.surChargement = { [weak self] in DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self?.placer() } }
        etat.charger()
        // le lendemain : nouveau tableau (vérifié chaque minute et au réveil du Mac)
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.etat.verifierJour() }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(reveil), name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(placer), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc func reveil() { etat.verifierJour(); placer() }

    // en haut à gauche de l'écran principal, sous la barre des menus ; la hauteur suit le tableau
    // par défaut en haut à gauche ; sinon là où on l'a glissé (on retient le coin haut-gauche, la hauteur suit le tableau)
    var enPlacement = false
    @objc func placer() {
        guard let ecran = NSScreen.screens.first else { return }
        let taille = hote.fittingSize
        let zone = ecran.visibleFrame
        let d = UserDefaults.standard
        var x = zone.minX + 14, haut = zone.maxY - 10
        if d.object(forKey: "tableau.x") != nil {
            let px = d.double(forKey: "tableau.x"), ph = d.double(forKey: "tableau.haut")
            // seulement si cet endroit est encore sur un écran branché
            if NSScreen.screens.contains(where: { $0.frame.insetBy(dx: -20, dy: -20).contains(NSPoint(x: px + 20, y: ph - 20)) }) { x = px; haut = ph }
        }
        enPlacement = true
        fenetre.setFrame(.init(x: x, y: haut - taille.height, width: taille.width, height: taille.height), display: true)
        enPlacement = false
    }
    @objc func deplace() {
        guard !enPlacement else { return }
        UserDefaults.standard.set(fenetre.frame.minX, forKey: "tableau.x")
        UserDefaults.standard.set(fenetre.frame.maxY, forKey: "tableau.haut")
    }
    @objc func remettre() {
        UserDefaults.standard.removeObject(forKey: "tableau.x"); UserDefaults.standard.removeObject(forKey: "tableau.haut")
        placer()
    }

    func menu() -> NSMenu {
        let m = NSMenu()
        m.addItem(withTitle: "Tableau précédent", action: #selector(precedent), keyEquivalent: "").target = self
        m.addItem(withTitle: "Tableau suivant", action: #selector(suivant), keyEquivalent: "").target = self
        m.addItem(withTitle: "Tableau du jour", action: #selector(duJour), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: "Remettre en haut à gauche", action: #selector(remettre), keyEquivalent: "").target = self
        let d = m.addItem(withTitle: "Ouvrir au démarrage", action: #selector(demarrage), keyEquivalent: "")
        d.target = self
        d.state = SMAppService.mainApp.status == .enabled ? .on : .off
        m.addItem(.separator())
        m.addItem(withTitle: "Quitter", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        return m
    }

    @objc func precedent() { etat.position -= 1 }
    @objc func suivant() { etat.position += 1 }
    @objc func duJour() { etat.position = etat.jour }

    @objc func demarrage(_ item: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
        } catch { NSSound.beep() }
        item.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    // clic : le tableau en grand dans Aperçu
    @objc func voirEnGrand() {
        guard let o = etat.affichee else { return }
        NSWorkspace.shared.open(etat.fichier(o))
    }
}

// MARK: - Icône (Tableau --icone sortie.png) : un tableau dans un cadre de verre

struct Icone: View {
    let image: NSImage?
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 230, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.05)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 230, style: .continuous)
                .stroke(LinearGradient(colors: [.white.opacity(0.35), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 8)
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
                    .frame(width: 620, height: 620)
                    .clipShape(RoundedRectangle(cornerRadius: 90, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 90, style: .continuous).stroke(Color(red: 0.86, green: 0.72, blue: 0.45), lineWidth: 10))
                    .shadow(color: .black.opacity(0.6), radius: 30, y: 16)
            }
        }
        .frame(width: 1024, height: 1024)
    }
}

let args = CommandLine.arguments
if let i = args.firstIndex(of: "--icone"), i + 1 < args.count {
    let src = args.count > i + 2 ? NSImage(contentsOfFile: args[i + 2]) : nil
    MainActor.assumeIsolated {
    let r = ImageRenderer(content: Icone(image: src))
    if let cg = r.cgImage, let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) {
        try? png.write(to: URL(fileURLWithPath: args[i + 1]))
    }
    }
    exit(0)
}

let app = NSApplication.shared
let delegue = App()
app.delegate = delegue
app.setActivationPolicy(.accessory)
app.run()
