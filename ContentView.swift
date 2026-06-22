import SwiftUI
import AppKit
import UniformTypeIdentifiers
import UserNotifications
import Carbon.HIToolbox

// MARK: - Cor por código hexadecimal

extension Color {
    init(hex: UInt) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255,
                  opacity: 1)
    }
}

// Gradientes reutilizados
let ringWarm = LinearGradient(
    colors: [Color(hex: 0xffb98a), Color(hex: 0xf486a8), Color(hex: 0xbda0e6)],
    startPoint: .topLeading, endPoint: .bottomTrailing)
let ringCool = LinearGradient(
    colors: [Color(hex: 0x8fd3c7), Color(hex: 0x76c4e0), Color(hex: 0xa3a8e6)],
    startPoint: .topLeading, endPoint: .bottomTrailing)
let primaryGrad = LinearGradient(
    colors: [Color(hex: 0xff9d6c), Color(hex: 0xf173a0), Color(hex: 0xb58be0)],
    startPoint: .leading, endPoint: .trailing)

// MARK: - Temas

enum AppTheme: String, CaseIterable, Identifiable {
    case fade = "Cor"
    case light = "Claro"
    case dark = "Escuro"
    var id: String { rawValue }

    var fg: Color {
        switch self {
        case .fade: return .white
        case .light: return Color(hex: 0x2c2336)
        case .dark: return Color(hex: 0xf3eef8)
        }
    }
    var muted: Color {
        switch self {
        case .fade: return .white.opacity(0.62)
        case .light: return Color(hex: 0x2c2336).opacity(0.55)
        case .dark: return .white.opacity(0.55)
        }
    }
    var track: Color {
        switch self {
        case .fade: return .white.opacity(0.16)
        case .light: return .black.opacity(0.10)
        case .dark: return .white.opacity(0.12)
        }
    }
    var chipBg: Color {
        switch self {
        case .fade: return .white.opacity(0.12)
        case .light: return .black.opacity(0.05)
        case .dark: return .white.opacity(0.07)
        }
    }
    var chipBorder: Color {
        switch self {
        case .fade: return .white.opacity(0.20)
        case .light: return .black.opacity(0.12)
        case .dark: return .white.opacity(0.15)
        }
    }
    var ghostBorder: Color {
        switch self {
        case .fade: return .white.opacity(0.35)
        case .light: return .black.opacity(0.22)
        case .dark: return .white.opacity(0.28)
        }
    }
    var ctrlBg: Color {
        switch self {
        case .fade: return .white.opacity(0.14)
        case .light: return .black.opacity(0.05)
        case .dark: return .white.opacity(0.07)
        }
    }
    var ctrlBorder: Color {
        switch self {
        case .fade: return .white.opacity(0.28)
        case .light: return .black.opacity(0.12)
        case .dark: return .white.opacity(0.18)
        }
    }
    var segBg: Color {
        switch self {
        case .fade: return .white.opacity(0.12)
        case .light: return .black.opacity(0.06)
        case .dark: return .white.opacity(0.08)
        }
    }
    var segActive: Color {
        switch self {
        case .fade: return .white.opacity(0.30)
        case .light: return .black.opacity(0.16)
        case .dark: return .white.opacity(0.22)
        }
    }

    @ViewBuilder var background: some View {
        switch self {
        case .fade:
            ZStack {
                LinearGradient(colors: [Color(hex: 0x40294f), Color(hex: 0x7c4264), Color(hex: 0xb97a52)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color(hex: 0xffb880).opacity(0.42), .clear],
                               center: UnitPoint(x: 0.18, y: 0.12), startRadius: 2, endRadius: 250)
                RadialGradient(colors: [Color(hex: 0xb080d6).opacity(0.5), .clear],
                               center: UnitPoint(x: 0.88, y: 0.86), startRadius: 2, endRadius: 270)
                RadialGradient(colors: [Color(hex: 0xf48caa).opacity(0.32), .clear],
                               center: UnitPoint(x: 0.70, y: 0.20), startRadius: 2, endRadius: 220)
            }
        case .light:
            LinearGradient(colors: [Color(hex: 0xfdfbff), Color(hex: 0xf1ebf6)],
                           startPoint: .top, endPoint: .bottom)
        case .dark:
            LinearGradient(colors: [Color(hex: 0x191521), Color(hex: 0x231c2f)],
                           startPoint: .top, endPoint: .bottom)
        }
    }
}

// MARK: - Preferências compartilhadas (tema, som, volume, notificações)

final class Prefs: ObservableObject {
    @Published var theme: AppTheme = .fade {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "henatoka.theme") }
    }
    @Published var volume: Double = 0.8 {
        didSet { UserDefaults.standard.set(volume, forKey: "henatoka.volume") }
    }
    @Published var menuBarOnly: Bool = false {
        didSet {
            UserDefaults.standard.set(menuBarOnly, forKey: "henatoka.menuBarOnly")
            applyActivationPolicy()
        }
    }
    @Published var notificationsEnabled: Bool = true {
        didSet { UserDefaults.standard.set(notificationsEnabled, forKey: "henatoka.notif") }
    }

    let builtInSounds = ["Glass", "Ping", "Hero", "Submarine", "Funk",
                         "Tink", "Sosumi", "Blow", "Bottle", "Frog",
                         "Morse", "Pop", "Purr", "Basso"]
    @Published var selectedSound = "Glass" {
        didSet { UserDefaults.standard.set(selectedSound, forKey: "henatoka.sound") }
    }
    @Published var usingCustomSound = false
    @Published var customSoundName = ""
    @Published var customSounds: [String] = []   // arquivos na pasta "musicas"

    // Duração do som do alarme: livre, de 5 s a 5 min — ou "até eu parar" (loop)
    @Published var alarmUntilStopped = true {
        didSet { UserDefaults.standard.set(alarmUntilStopped, forKey: "henatoka.alarmInf") }
    }
    @Published var alarmSeconds = 30 {
        didSet { UserDefaults.standard.set(alarmSeconds, forKey: "henatoka.alarmSec") }
    }
    // Tempo efetivo usado pelo alarme em loop (0 = nunca para sozinho)
    var alarmEffective: Int { alarmUntilStopped ? 0 : alarmSeconds }
    func alarmTimeLabel(_ s: Int) -> String {
        if s < 60 { return "\(s) s" }
        let m = s / 60, r = s % 60
        return r == 0 ? "\(m) min" : "\(m) min \(r) s"
    }

    private var customSound: NSSound?
    private var activeSound: NSSound?
    private var alarmStopItem: DispatchWorkItem?

    init() {
        let d = UserDefaults.standard
        if let raw = d.string(forKey: "henatoka.theme"), let t = AppTheme(rawValue: raw) { theme = t }
        if d.object(forKey: "henatoka.volume") != nil { volume = d.double(forKey: "henatoka.volume") }
        menuBarOnly = d.bool(forKey: "henatoka.menuBarOnly")
        if d.object(forKey: "henatoka.notif") != nil { notificationsEnabled = d.bool(forKey: "henatoka.notif") }
        if d.object(forKey: "henatoka.alarmInf") != nil { alarmUntilStopped = d.bool(forKey: "henatoka.alarmInf") }
        if d.object(forKey: "henatoka.alarmSec") != nil { alarmSeconds = max(5, d.integer(forKey: "henatoka.alarmSec")) }
        if let s = d.string(forKey: "henatoka.sound") { selectedSound = s }
        refreshCustomSounds()
        if d.bool(forKey: "henatoka.usingCustom"), let name = d.string(forKey: "henatoka.customName") {
            let fileURL = musicasDir().appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: fileURL.path),
               let s = NSSound(contentsOf: fileURL, byReference: false) {
                customSound = s
                customSoundName = name
                usingCustomSound = true
            }
        }
    }

    // ~/Library/Application Support/henatoka/musicas
    func musicasDir() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("henatoka/musicas", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func refreshCustomSounds() {
        let exts: Set<String> = ["mp3", "wav", "m4a", "aiff", "aif", "caf", "aac"]
        let files = (try? FileManager.default.contentsOfDirectory(
            at: musicasDir(), includingPropertiesForKeys: nil)) ?? []
        customSounds = files
            .filter { exts.contains($0.pathExtension.lowercased()) }
            .map { $0.lastPathComponent }
            .sorted()
    }

    func applyActivationPolicy() {
        NSApp.setActivationPolicy(menuBarOnly ? .accessory : .regular)
    }

    var currentSoundName: String { usingCustomSound ? customSoundName : selectedSound }
    func selectSound(_ s: String) {
        selectedSound = s
        usingCustomSound = false
        UserDefaults.standard.set(false, forKey: "henatoka.usingCustom")
    }
    func selectCustom(_ name: String) {
        let fileURL = musicasDir().appendingPathComponent(name)
        guard let s = NSSound(contentsOf: fileURL, byReference: false) else { return }
        customSound = s
        customSoundName = name
        usingCustomSound = true
        UserDefaults.standard.set(true, forKey: "henatoka.usingCustom")
        UserDefaults.standard.set(name, forKey: "henatoka.customName")
    }
    func preview() { play(loop: false) }
    func playAlarm(loop: Bool = true) {
        play(loop: loop)
        alarmStopItem?.cancel()
        alarmStopItem = nil
        // Só o alarme em loop (do timer) para sozinho; o "ding" do Pomodoro toca uma vez
        let dur = alarmEffective
        if loop && dur > 0 {
            let item = DispatchWorkItem { [weak self] in self?.stopAlarm() }
            alarmStopItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(dur), execute: item)
        }
    }

    private func play(loop: Bool) {
        stopAlarm()
        let snd: NSSound? = usingCustomSound ? customSound : NSSound(named: NSSound.Name(selectedSound))
        guard let s = snd else { return }
        s.stop()
        s.volume = Float(volume)
        s.loops = loop
        s.play()
        activeSound = s
    }

    func stopAlarm() {
        alarmStopItem?.cancel()
        alarmStopItem = nil
        activeSound?.stop()
        activeSound = nil
    }

    func chooseCustomSound() {
        let panel = NSOpenPanel()
        panel.title = "Escolha um som"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.audio]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let dest = musicasDir().appendingPathComponent(url.lastPathComponent)
        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: url, to: dest)
            refreshCustomSounds()
            selectCustom(url.lastPathComponent)
        } catch {
            // Se não der pra copiar, ao menos toca nesta sessão
            if let s = NSSound(contentsOf: url, byReference: false) {
                customSound = s
                customSoundName = url.lastPathComponent
                usingCustomSound = true
            }
        }
    }

    func notify(_ body: String, category: String? = nil) {
        guard notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "henatoka"
        content.body = body
        if let category { content.categoryIdentifier = category }
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}

// MARK: - Atalho global (Carbon) configurável

final class HotKeyManager: ObservableObject {
    static let shared = HotKeyManager()

    @Published private(set) var display: String = "⌃⌥Espaço"
    private(set) var keyCode: UInt32 = UInt32(kVK_Space)
    private(set) var mods: UInt32 = UInt32(controlKey | optionKey)
    var onTrigger: (() -> Void)?

    private var ref: EventHotKeyRef?
    private var installed = false

    init() {
        let d = UserDefaults.standard
        if d.object(forKey: "hk.key") != nil {
            keyCode = UInt32(d.integer(forKey: "hk.key"))
            mods = UInt32(d.integer(forKey: "hk.mods"))
            display = d.string(forKey: "hk.disp") ?? display
        }
    }

    private func installHandler() {
        guard !installed else { return }
        installed = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: OSType(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { (_, _, _) -> OSStatus in
            HotKeyManager.shared.onTrigger?()
            return noErr
        }, 1, &spec, nil, nil)
    }

    func registerCurrent() {
        installHandler()
        if let r = ref { UnregisterEventHotKey(r); ref = nil }
        let id = EventHotKeyID(signature: OSType(0x484B4559), id: 1) // 'HKEY'
        RegisterEventHotKey(keyCode, mods, id, GetApplicationEventTarget(), 0, &ref)
    }

    func update(keyCode: UInt32, mods: UInt32, display: String) {
        self.keyCode = keyCode
        self.mods = mods
        self.display = display
        let d = UserDefaults.standard
        d.set(Int(keyCode), forKey: "hk.key")
        d.set(Int(mods), forKey: "hk.mods")
        d.set(display, forKey: "hk.disp")
        registerCurrent()
    }
}

func hotkeyKeyName(_ keyCode: UInt16, _ chars: String?) -> String {
    switch Int(keyCode) {
    case kVK_Space: return "Espaço"
    case kVK_Return, kVK_ANSI_KeypadEnter: return "↩"
    case kVK_Tab: return "⇥"
    case kVK_LeftArrow: return "←"
    case kVK_RightArrow: return "→"
    case kVK_UpArrow: return "↑"
    case kVK_DownArrow: return "↓"
    default:
        if let c = chars, !c.isEmpty, c != " " { return c.uppercased() }
        return "Tecla \(keyCode)"
    }
}

func hotkeyDisplay(_ flags: NSEvent.ModifierFlags, _ keyCode: UInt16, _ chars: String?) -> String {
    var s = ""
    if flags.contains(.control) { s += "⌃" }
    if flags.contains(.option) { s += "⌥" }
    if flags.contains(.shift) { s += "⇧" }
    if flags.contains(.command) { s += "⌘" }
    return s + hotkeyKeyName(keyCode, chars)
}

// MARK: - Ações das notificações

final class NotifActions {
    static let shared = NotifActions()
    var timerRepeat: (() -> Void)?
    var timerStop: (() -> Void)?
    var pomoSkip: (() -> Void)?
    var pomoPause: (() -> Void)?
}

// MARK: - Timer simples

final class TimerModel: ObservableObject {
    unowned let prefs: Prefs

    @Published var totalSeconds: Int = 5 * 60 {
        didSet { UserDefaults.standard.set(totalSeconds, forKey: "henatoka.duration") }
    }
    @Published var displaySeconds: Int = 5 * 60
    @Published var isRunning = false
    @Published var isFinished = false

    private var endDate: Date?
    private var pausedRemaining: Double = 5 * 60
    private var ticker: Timer?

    init(prefs: Prefs) {
        self.prefs = prefs
        let saved = UserDefaults.standard.integer(forKey: "henatoka.duration")
        if saved > 0 {
            totalSeconds = saved
            pausedRemaining = Double(saved)
            displaySeconds = saved
        }
    }

    func liveRemaining() -> Double {
        if isRunning, let e = endDate { return max(0, e.timeIntervalSinceNow) }
        return pausedRemaining
    }
    var remainingFraction: Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1, max(0, liveRemaining() / Double(totalSeconds)))
    }
    var statusText: String {
        if isFinished { return "Tempo!" }
        return isRunning ? "Em andamento" : "Pronto"
    }
    var menuBarText: String { isFinished ? "Tempo!" : fmt(displaySeconds) }
    func fmt(_ s: Int) -> String { String(format: "%02d:%02d", s / 60, s % 60) }

    func setDuration(minutes: Int, seconds: Int) {
        let t = max(0, minutes * 60 + seconds)
        totalSeconds = t
        pausedRemaining = Double(t)
        displaySeconds = t
        isFinished = false
        isRunning = false
        endDate = nil
        stopTicker()
        prefs.stopAlarm()
    }

    func start() {
        guard pausedRemaining > 0 else { return }
        endDate = Date().addingTimeInterval(pausedRemaining)
        isRunning = true
        isFinished = false
        startTicker()
    }

    func pause() {
        pausedRemaining = liveRemaining()
        displaySeconds = max(0, Int(ceil(pausedRemaining)))
        isRunning = false
        endDate = nil
        stopTicker()
    }

    func reset() {
        isRunning = false
        isFinished = false
        endDate = nil
        pausedRemaining = Double(totalSeconds)
        displaySeconds = totalSeconds
        stopTicker()
        prefs.stopAlarm()
    }

    func dismissAlarm() {
        prefs.stopAlarm()
        isFinished = false
        pausedRemaining = Double(totalSeconds)
        displaySeconds = totalSeconds
    }

    // Adiciona ou tira tempo (mesmo com o timer rodando); não passa de zero
    func addMinutes(_ m: Int) {
        let cur = liveRemaining()
        let newRem = max(0, cur + Double(m * 60))
        let delta = Int((newRem - cur).rounded())
        totalSeconds = max(1, totalSeconds + delta)
        isFinished = false
        if newRem <= 0 {
            isRunning = false
            endDate = nil
            pausedRemaining = 0
            displaySeconds = 0
            stopTicker()
            return
        }
        if isRunning {
            endDate = Date().addingTimeInterval(newRem)
        } else {
            pausedRemaining = newRem
        }
        displaySeconds = max(0, Int(ceil(newRem)))
    }

    // Recomeça do tempo cheio (usado pela ação "Repetir" da notificação)
    func restart() {
        prefs.stopAlarm()
        isFinished = false
        pausedRemaining = Double(totalSeconds)
        displaySeconds = totalSeconds
        start()
    }

    private func startTicker() {
        stopTicker()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self else { return }
            let rem = self.liveRemaining()
            self.displaySeconds = max(0, Int(ceil(rem)))
            if rem <= 0 { self.finish() }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }
    private func stopTicker() { ticker?.invalidate(); ticker = nil }

    private func finish() {
        isRunning = false
        isFinished = true
        displaySeconds = 0
        pausedRemaining = 0
        endDate = nil
        stopTicker()
        NSApp.requestUserAttention(.criticalRequest)
        prefs.playAlarm(loop: true)
        prefs.notify("Tempo esgotado!", category: "TIMER_DONE")
    }
}

// MARK: - Pomodoro

enum PomoPhase {
    case foco, pausa, pausaLonga
    var label: String {
        switch self {
        case .foco: return "Foco"
        case .pausa: return "Pausa"
        case .pausaLonga: return "Pausa longa"
        }
    }
}

final class PomodoroModel: ObservableObject {
    unowned let prefs: Prefs

    @Published var focoMin = 25 { didSet { save("pomo.foco", focoMin); refreshIfIdle() } }
    @Published var pausaMin = 5 { didSet { save("pomo.pausa", pausaMin); refreshIfIdle() } }
    @Published var pausaLongaMin = 15 { didSet { save("pomo.longa", pausaLongaMin); refreshIfIdle() } }
    @Published var ciclos = 4 { didSet { UserDefaults.standard.set(ciclos, forKey: "pomo.ciclos") } }
    @Published var autoAdvance = true { didSet { UserDefaults.standard.set(autoAdvance, forKey: "pomo.auto") } }

    @Published var phase: PomoPhase = .foco
    @Published var round = 1
    @Published var displaySeconds = 25 * 60
    @Published var isRunning = false

    private var endDate: Date?
    private var pausedRemaining: Double = 25 * 60
    private var ticker: Timer?

    init(prefs: Prefs) {
        self.prefs = prefs
        let d = UserDefaults.standard
        if d.object(forKey: "pomo.foco") != nil { focoMin = max(1, d.integer(forKey: "pomo.foco")) }
        if d.object(forKey: "pomo.pausa") != nil { pausaMin = max(1, d.integer(forKey: "pomo.pausa")) }
        if d.object(forKey: "pomo.longa") != nil { pausaLongaMin = max(1, d.integer(forKey: "pomo.longa")) }
        if d.object(forKey: "pomo.ciclos") != nil { ciclos = max(1, d.integer(forKey: "pomo.ciclos")) }
        if d.object(forKey: "pomo.auto") != nil { autoAdvance = d.bool(forKey: "pomo.auto") }
        resetPhaseTime()
    }

    private func save(_ key: String, _ value: Int) { UserDefaults.standard.set(value, forKey: key) }
    private func refreshIfIdle() { if !isRunning { resetPhaseTime() } }

    var phaseTotal: Int {
        switch phase {
        case .foco: return focoMin * 60
        case .pausa: return pausaMin * 60
        case .pausaLonga: return pausaLongaMin * 60
        }
    }
    func liveRemaining() -> Double {
        if isRunning, let e = endDate { return max(0, e.timeIntervalSinceNow) }
        return pausedRemaining
    }
    var remainingFraction: Double {
        let t = phaseTotal
        guard t > 0 else { return 0 }
        return min(1, max(0, liveRemaining() / Double(t)))
    }
    var statusText: String { phase.label }
    var roundText: String { "Ciclo \(round) de \(ciclos)" }
    var menuBarText: String { fmt(displaySeconds) }
    func fmt(_ s: Int) -> String { String(format: "%02d:%02d", s / 60, s % 60) }

    private func resetPhaseTime() {
        pausedRemaining = Double(phaseTotal)
        displaySeconds = phaseTotal
        endDate = nil
    }

    func start() {
        guard pausedRemaining > 0 else { return }
        endDate = Date().addingTimeInterval(pausedRemaining)
        isRunning = true
        startTicker()
    }
    func pause() {
        pausedRemaining = liveRemaining()
        displaySeconds = max(0, Int(ceil(pausedRemaining)))
        isRunning = false
        endDate = nil
        stopTicker()
    }
    func reset() {
        isRunning = false
        endDate = nil
        stopTicker()
        prefs.stopAlarm()
        phase = .foco
        round = 1
        resetPhaseTime()
    }
    func skip() {
        let wasRunning = isRunning
        stopTicker()
        isRunning = false
        endDate = nil
        advancePhase(autostart: wasRunning)
    }

    private func startTicker() {
        stopTicker()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self else { return }
            let rem = self.liveRemaining()
            self.displaySeconds = max(0, Int(ceil(rem)))
            if rem <= 0 { self.phaseEnded() }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }
    private func stopTicker() { ticker?.invalidate(); ticker = nil }

    private func phaseEnded() {
        stopTicker()
        isRunning = false
        endDate = nil
        let msg = (phase == .foco) ? "Fim do foco — hora da pausa!" : "Fim da pausa — volte ao foco!"
        prefs.playAlarm(loop: false)
        prefs.notify(msg, category: "POMO_PHASE")
        NSApp.requestUserAttention(.informationalRequest)
        advancePhase(autostart: autoAdvance)
    }

    private func advancePhase(autostart: Bool) {
        switch phase {
        case .foco:
            phase = (round >= ciclos) ? .pausaLonga : .pausa
        case .pausa:
            round += 1
            phase = .foco
        case .pausaLonga:
            round = 1
            phase = .foco
        }
        resetPhaseTime()
        if autostart { start() }
    }
}

// MARK: - AppDelegate (notificações + política de janela)

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }

        let repeatA = UNNotificationAction(identifier: "timer.repeat", title: "Repetir", options: [])
        let stopA = UNNotificationAction(identifier: "timer.stop", title: "Parar", options: [.destructive])
        let timerCat = UNNotificationCategory(identifier: "TIMER_DONE",
                                              actions: [repeatA, stopA], intentIdentifiers: [], options: [])
        let skipA = UNNotificationAction(identifier: "pomo.skip", title: "Pular", options: [])
        let pauseA = UNNotificationAction(identifier: "pomo.pause", title: "Pausar", options: [])
        let pomoCat = UNNotificationCategory(identifier: "POMO_PHASE",
                                             actions: [skipA, pauseA], intentIdentifiers: [], options: [])
        center.setNotificationCategories([timerCat, pomoCat])

        HotKeyManager.shared.registerCurrent()

        if UserDefaults.standard.bool(forKey: "henatoka.menuBarOnly") {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let id = response.actionIdentifier
        DispatchQueue.main.async {
            switch id {
            case "timer.repeat": NotifActions.shared.timerRepeat?()
            case "timer.stop": NotifActions.shared.timerStop?()
            case "pomo.skip": NotifActions.shared.pomoSkip?()
            case "pomo.pause": NotifActions.shared.pomoPause?()
            default: break
            }
        }
        completionHandler()
    }
}

// MARK: - Anel reutilizável

struct RingView: View {
    let fraction: () -> Double
    let timeText: String
    let statusText: String
    let gradient: LinearGradient
    let theme: AppTheme
    var isActive: Bool = false

    // O arco do anel (mesmo desenho usado animado e estático)
    private var arc: some View {
        Circle()
            .trim(from: 0, to: fraction())
            .stroke(gradient, style: StrokeStyle(lineWidth: 12, lineCap: .round))
            .rotationEffect(.degrees(-90))
    }

    var body: some View {
        ZStack {
            Circle().stroke(theme.track, lineWidth: 12)
            // Anima a ~60fps só quando está rodando; senão fica estático (gasta ~zero)
            if isActive {
                TimelineView(.animation) { _ in arc }
            } else {
                arc
            }
            VStack(spacing: 2) {
                Text(timeText)
                    .font(.system(size: 54, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(theme.fg)
                Text(statusText)
                    .font(.system(size: 14))
                    .foregroundStyle(theme.muted)
            }
        }
        .frame(width: 240, height: 240)
        .padding(.vertical, 4)
    }
}

// MARK: - Configurações

struct SettingsView: View {
    @EnvironmentObject var prefs: Prefs

    var body: some View {
        ZStack {
            prefs.theme.background
            VStack(alignment: .leading, spacing: 14) {
                Text("Configurações")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(prefs.theme.fg)

                Text("Tema").font(.system(size: 12)).foregroundStyle(prefs.theme.muted)
                themePicker

                Text("Som do alarme").font(.system(size: 12)).foregroundStyle(prefs.theme.muted)
                HStack(spacing: 8) {
                    Menu {
                        ForEach(prefs.builtInSounds, id: \.self) { s in
                            Button(s) { prefs.selectSound(s) }
                        }
                        if !prefs.customSounds.isEmpty {
                            Divider()
                            Section("Meus sons") {
                                ForEach(prefs.customSounds, id: \.self) { name in
                                    Button(name) { prefs.selectCustom(name) }
                                }
                            }
                        }
                    } label: {
                        HStack {
                            Image(systemName: "music.note")
                            Text(prefs.currentSoundName).lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.down").font(.system(size: 11))
                        }
                        .font(.system(size: 14))
                        .foregroundStyle(prefs.theme.fg)
                        .padding(.horizontal, 12)
                        .frame(height: 38)
                        .frame(maxWidth: .infinity)
                        .background(prefs.theme.ctrlBg, in: RoundedRectangle(cornerRadius: 11))
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)

                    Button { prefs.preview() } label: {
                        Image(systemName: "play.fill")
                            .foregroundStyle(prefs.theme.fg)
                            .frame(width: 44, height: 38)
                    }
                    .buttonStyle(.plain)
                    .background(prefs.theme.ctrlBg, in: RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(prefs.theme.ctrlBorder, lineWidth: 1))
                }

                Text("Volume").font(.system(size: 12)).foregroundStyle(prefs.theme.muted)
                HStack(spacing: 10) {
                    Image(systemName: "speaker.fill").foregroundStyle(prefs.theme.muted)
                    Slider(value: $prefs.volume, in: 0...1).tint(Color(hex: 0xf173a0))
                    Text("\(Int(prefs.volume * 100))%")
                        .font(.system(size: 13)).monospacedDigit()
                        .foregroundStyle(prefs.theme.fg)
                        .frame(width: 42, alignment: .trailing)
                }

                Toggle(isOn: $prefs.alarmUntilStopped) {
                    Text("Tocar o alarme até eu parar")
                        .font(.system(size: 13))
                        .foregroundStyle(prefs.theme.fg)
                }
                .tint(Color(hex: 0xf173a0))

                if !prefs.alarmUntilStopped {
                    HStack {
                        Text("Tocar o alarme por")
                            .font(.system(size: 12)).foregroundStyle(prefs.theme.muted)
                        Spacer()
                        Text(prefs.alarmTimeLabel(prefs.alarmSeconds))
                            .font(.system(size: 13, weight: .medium)).monospacedDigit()
                            .foregroundStyle(prefs.theme.fg)
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "bell.fill").foregroundStyle(prefs.theme.muted)
                        Slider(
                            value: Binding(
                                get: { Double(prefs.alarmSeconds) },
                                set: { prefs.alarmSeconds = Int(($0 / 5).rounded()) * 5 }
                            ),
                            in: 5...300, step: 5
                        )
                        .tint(Color(hex: 0xf173a0))
                    }
                }

                Button { prefs.chooseCustomSound() } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text(prefs.usingCustomSound ? prefs.customSoundName : "Carregar meu som…").lineLimit(1)
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(prefs.theme.muted)
                    .frame(maxWidth: .infinity, minHeight: 38)
                }
                .buttonStyle(.plain)
                .overlay(RoundedRectangle(cornerRadius: 11)
                    .strokeBorder(prefs.theme.ghostBorder, style: StrokeStyle(lineWidth: 1, dash: [4])))

                Divider().padding(.vertical, 2)

                Toggle(isOn: $prefs.notificationsEnabled) {
                    Text("Notificações do sistema")
                        .font(.system(size: 13))
                        .foregroundStyle(prefs.theme.fg)
                }
                .tint(Color(hex: 0xf173a0))

                Toggle(isOn: $prefs.menuBarOnly) {
                    Text("Só na barra de menus (sem ícone no Dock)")
                        .font(.system(size: 13))
                        .foregroundStyle(prefs.theme.fg)
                }
                .tint(Color(hex: 0xf173a0))

                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Atalho global")
                            .font(.system(size: 13))
                            .foregroundStyle(prefs.theme.fg)
                        Text("inicia / pausa de qualquer app")
                            .font(.system(size: 11))
                            .foregroundStyle(prefs.theme.muted)
                    }
                    Spacer()
                    HotkeyRecorder(theme: prefs.theme)
                }
            }
            .padding(20)
        }
        .frame(width: 300)
        .onAppear { prefs.refreshCustomSounds() }
    }

    private var themePicker: some View {
        HStack(spacing: 3) {
            ForEach(AppTheme.allCases) { t in
                Button(t.rawValue) { prefs.theme = t }
                    .buttonStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(prefs.theme.fg)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(prefs.theme == t ? prefs.theme.segActive : Color.clear,
                                in: RoundedRectangle(cornerRadius: 7))
            }
        }
        .padding(3)
        .background(prefs.theme.segBg, in: RoundedRectangle(cornerRadius: 9))
    }
}

// MARK: - Gravador de atalho global

struct HotkeyRecorder: View {
    @ObservedObject var hk = HotKeyManager.shared
    let theme: AppTheme
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button { recording ? stop() : start() } label: {
            Text(recording ? "Pressione…" : hk.display)
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(recording ? Color(hex: 0xf173a0) : theme.fg)
                .frame(minWidth: 70)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(theme.ctrlBg, in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9)
                    .stroke(recording ? Color(hex: 0xf173a0) : theme.ctrlBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help("Clique e pressione a combinação de teclas")
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil // não deixa a tecla "vazar" para a interface
        }
    }

    private func stop() {
        recording = false
        if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
    }

    private func handle(_ event: NSEvent) {
        if Int(event.keyCode) == kVK_Escape { stop(); return } // Esc cancela
        let flags = event.modifierFlags
        var carbon: UInt32 = 0
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }
        if flags.contains(.option) { carbon |= UInt32(optionKey) }
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        if flags.contains(.shift) { carbon |= UInt32(shiftKey) }
        guard carbon != 0 else { return } // exige ao menos um modificador
        let disp = hotkeyDisplay(flags, event.keyCode, event.charactersIgnoringModifiers)
        hk.update(keyCode: UInt32(event.keyCode), mods: carbon, display: disp)
        stop()
    }
}

// MARK: - Janela principal com abas

enum AppTab { case timer, pomodoro }

struct RootView: View {
    @EnvironmentObject var prefs: Prefs
    @EnvironmentObject var timer: TimerModel
    @EnvironmentObject var pomodoro: PomodoroModel

    @State private var tab: AppTab = .timer
    @State private var showSettings = false
    @State private var showCustom = false
    @State private var showPomoConfig = false

    var body: some View {
        ZStack {
            prefs.theme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                header
                tabBar
                if tab == .timer { timerTab } else { pomodoroTab }
            }
            .padding(20)
        }
        .frame(width: 380)
        .overlay { if timer.isFinished { timerAlarm } }
    }

    // Cabeçalho

    private var header: some View {
        HStack(spacing: 6) {
            Text("henatoka")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(prefs.theme.fg)
            Spacer()
            Button { minimizeToMenuBar() } label: {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(prefs.theme.fg)
                    .frame(width: 26, height: 24)
                    .background(prefs.theme.segBg, in: RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .help("Minimizar para a barra de menus")
            Button { showSettings.toggle() } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(prefs.theme.fg)
                    .frame(width: 26, height: 24)
                    .background(prefs.theme.segBg, in: RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .help("Configurações")
            .popover(isPresented: $showSettings, arrowEdge: .top) {
                SettingsView().environmentObject(prefs)
            }
            Button { NSApplication.shared.terminate(nil) } label: {
                Image(systemName: "power")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xff6b6b))
                    .frame(width: 26, height: 24)
                    .background(prefs.theme.segBg, in: RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .help("Sair do henatoka (fecha o app por completo)")
        }
    }

    private var tabBar: some View {
        HStack(spacing: 3) {
            tabButton("Timer", .timer)
            tabButton("Pomodoro", .pomodoro)
        }
        .padding(3)
        .background(prefs.theme.segBg, in: RoundedRectangle(cornerRadius: 9))
    }

    private func tabButton(_ title: String, _ value: AppTab) -> some View {
        Button(title) { tab = value }
            .buttonStyle(.plain)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(prefs.theme.fg)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(tab == value ? prefs.theme.segActive : Color.clear,
                        in: RoundedRectangle(cornerRadius: 7))
    }

    private func minimizeToMenuBar() {
        (NSApp.keyWindow ?? NSApp.mainWindow)?.orderOut(nil)
    }

    // Aba Timer

    private var timerTab: some View {
        VStack(spacing: 16) {
            RingView(fraction: { timer.remainingFraction },
                     timeText: timer.fmt(timer.displaySeconds),
                     statusText: timer.statusText,
                     gradient: ringWarm,
                     theme: prefs.theme,
                     isActive: timer.isRunning)

            if !timer.isFinished {
                presetRow
                if showCustom { stepperRow }
            }

            HStack(spacing: 10) {
                Button { timer.isRunning ? timer.pause() : timer.start() } label: {
                    Text(timer.isRunning ? "Pausar" : "Iniciar")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(.plain)
                .background(primaryGrad, in: RoundedRectangle(cornerRadius: 12))
                .keyboardShortcut(.space, modifiers: [])
                .disabled(timer.displaySeconds == 0 && !timer.isRunning)

                Button { timer.reset() } label: {
                    Text("Zerar")
                        .font(.system(size: 15))
                        .foregroundStyle(prefs.theme.fg)
                        .frame(width: 92, height: 42)
                }
                .buttonStyle(.plain)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(prefs.theme.ghostBorder, lineWidth: 1))
            }

            if !timer.isFinished {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        addButton("+1 min", 1)
                        addButton("+5 min", 5)
                    }
                    HStack(spacing: 8) {
                        addButton("−1 min", -1)
                        addButton("−5 min", -5)
                    }
                }
            }
        }
    }

    private func addButton(_ title: String, _ minutes: Int) -> some View {
        Button { timer.addMinutes(minutes) } label: {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(prefs.theme.fg)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(prefs.theme.chipBg, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(prefs.theme.chipBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private let presets = [1, 5, 15, 25]

    private var presetRow: some View {
        HStack(spacing: 7) {
            ForEach(presets, id: \.self) { m in
                Button("\(m)") { timer.setDuration(minutes: m, seconds: 0) }
                    .buttonStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundStyle(prefs.theme.fg)
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .background(prefs.theme.chipBg, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(prefs.theme.chipBorder, lineWidth: 1))
            }
            Button { showCustom.toggle() } label: {
                HStack(spacing: 5) {
                    Image(systemName: "pencil").font(.system(size: 12))
                    Text("Outro")
                }
                .font(.system(size: 13))
                .foregroundStyle(prefs.theme.fg)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(showCustom ? prefs.theme.segActive : prefs.theme.chipBg,
                            in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(prefs.theme.chipBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .disabled(timer.isRunning)
    }

    private var stepperRow: some View {
        HStack(spacing: 20) {
            Stepper(value: Binding(
                get: { timer.totalSeconds / 60 },
                set: { timer.setDuration(minutes: $0, seconds: timer.totalSeconds % 60) }
            ), in: 0...180) {
                Text("\(timer.totalSeconds / 60) min")
                    .font(.system(size: 13)).monospacedDigit()
                    .foregroundStyle(prefs.theme.fg)
            }
            Stepper(value: Binding(
                get: { timer.totalSeconds % 60 },
                set: { timer.setDuration(minutes: timer.totalSeconds / 60, seconds: $0) }
            ), in: 0...59) {
                Text("\(timer.totalSeconds % 60) seg")
                    .font(.system(size: 13)).monospacedDigit()
                    .foregroundStyle(prefs.theme.fg)
            }
        }
        .disabled(timer.isRunning)
    }

    private var timerAlarm: some View {
        VStack(spacing: 16) {
            Image(systemName: "bell.fill").font(.system(size: 40)).foregroundStyle(Color(hex: 0xf173a0))
            Text("Tempo esgotado!").font(.system(size: 22, weight: .bold)).foregroundStyle(.primary)
            Button { timer.dismissAlarm() } label: {
                Text("Parar")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 140, height: 42)
            }
            .buttonStyle(.plain)
            .background(primaryGrad, in: RoundedRectangle(cornerRadius: 12))
            .keyboardShortcut(.defaultAction)
        }
        .padding(36)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .shadow(radius: 20)
    }

    // Aba Pomodoro

    private var pomodoroTab: some View {
        VStack(spacing: 14) {
            RingView(fraction: { pomodoro.remainingFraction },
                     timeText: pomodoro.fmt(pomodoro.displaySeconds),
                     statusText: pomodoro.statusText,
                     gradient: pomodoro.phase == .foco ? ringWarm : ringCool,
                     theme: prefs.theme,
                     isActive: pomodoro.isRunning)

            Text(pomodoro.roundText)
                .font(.system(size: 13))
                .foregroundStyle(prefs.theme.muted)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(prefs.theme.chipBg, in: Capsule())

            HStack(spacing: 10) {
                Button { pomodoro.isRunning ? pomodoro.pause() : pomodoro.start() } label: {
                    Text(pomodoro.isRunning ? "Pausar" : "Iniciar")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(.plain)
                .background(primaryGrad, in: RoundedRectangle(cornerRadius: 12))

                Button { pomodoro.skip() } label: {
                    Image(systemName: "forward.end.fill")
                        .foregroundStyle(prefs.theme.fg)
                        .frame(width: 50, height: 42)
                }
                .buttonStyle(.plain)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(prefs.theme.ghostBorder, lineWidth: 1))
                .help("Pular fase")

                Button { pomodoro.reset() } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .foregroundStyle(prefs.theme.fg)
                        .frame(width: 50, height: 42)
                }
                .buttonStyle(.plain)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(prefs.theme.ghostBorder, lineWidth: 1))
                .help("Reiniciar")
            }

            Button { showPomoConfig.toggle() } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 12))
                    Text(showPomoConfig ? "Ocultar ajustes" : "Ajustar ciclos")
                }
                .font(.system(size: 13))
                .foregroundStyle(prefs.theme.muted)
                .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.plain)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(prefs.theme.chipBorder, lineWidth: 1))

            if showPomoConfig {
                VStack(spacing: 8) {
                    pomoStepper("Foco", value: $pomodoro.focoMin, range: 1...90, unit: "min")
                    pomoStepper("Pausa", value: $pomodoro.pausaMin, range: 1...60, unit: "min")
                    pomoStepper("Pausa longa", value: $pomodoro.pausaLongaMin, range: 1...60, unit: "min")
                    pomoStepper("Ciclos até a longa", value: $pomodoro.ciclos, range: 1...10, unit: "")
                    Toggle(isOn: $pomodoro.autoAdvance) {
                        Text("Avançar automaticamente")
                            .font(.system(size: 13))
                            .foregroundStyle(prefs.theme.fg)
                    }
                    .tint(Color(hex: 0xf173a0))
                }
                .disabled(pomodoro.isRunning)
            }
        }
    }

    private func pomoStepper(_ title: String, value: Binding<Int>, range: ClosedRange<Int>, unit: String) -> some View {
        Stepper(value: value, in: range) {
            HStack {
                Text(title).font(.system(size: 13)).foregroundStyle(prefs.theme.fg)
                Spacer()
                Text(unit.isEmpty ? "\(value.wrappedValue)" : "\(value.wrappedValue) \(unit)")
                    .font(.system(size: 13)).monospacedDigit()
                    .foregroundStyle(prefs.theme.muted)
            }
        }
    }
}

#Preview {
    let p = Prefs()
    return RootView()
        .environmentObject(p)
        .environmentObject(TimerModel(prefs: p))
        .environmentObject(PomodoroModel(prefs: p))
}
