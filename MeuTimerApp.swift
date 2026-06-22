import SwiftUI
import UserNotifications

@main
struct MeuTimerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var prefs: Prefs
    @StateObject private var timer: TimerModel
    @StateObject private var pomodoro: PomodoroModel

    init() {
        let p = Prefs()
        let t = TimerModel(prefs: p)
        let po = PomodoroModel(prefs: p)
        _prefs = StateObject(wrappedValue: p)
        _timer = StateObject(wrappedValue: t)
        _pomodoro = StateObject(wrappedValue: po)

        // Atalho global: pausa o que estiver rodando; senão inicia o timer
        HotKeyManager.shared.onTrigger = { [weak t, weak po] in
            if po?.isRunning == true { po?.pause() }
            else if t?.isRunning == true { t?.pause() }
            else { t?.start() }
        }

        // Ações dos botões nas notificações
        NotifActions.shared.timerRepeat = { [weak t] in t?.restart() }
        NotifActions.shared.timerStop = { [weak t] in t?.dismissAlarm() }
        NotifActions.shared.pomoSkip = { [weak po] in po?.skip() }
        NotifActions.shared.pomoPause = { [weak po] in po?.pause() }
    }

    var body: some Scene {
        // Janela principal
        WindowGroup {
            RootView()
                .environmentObject(prefs)
                .environmentObject(timer)
                .environmentObject(pomodoro)
                .frame(minWidth: 380, minHeight: 560)
        }
        .windowResizability(.contentSize)

        // Item na barra de menus com o tempo ao vivo (timer ou pomodoro em andamento)
        MenuBarExtra {
            RootView()
                .environmentObject(prefs)
                .environmentObject(timer)
                .environmentObject(pomodoro)
                .frame(width: 380)
        } label: {
            Text(menuText)
        }
        .menuBarExtraStyle(.window)
    }

    private var menuText: String {
        if pomodoro.isRunning { return pomodoro.menuBarText }
        return timer.menuBarText
    }
}
