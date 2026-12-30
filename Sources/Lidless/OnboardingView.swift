import SwiftUI

/// First-run setup walkthrough. Explains what Lidless does and walks the user
/// through the one optional system step — installing the background helper —
/// then hands off to the menu bar. Surfaces existing `AppState` flows only; it
/// introduces no new permission logic. The last page shows where the bug button
/// is, one time for each install (Sources/Lidless/PublikReport.swift).
struct OnboardingView: View {
    @EnvironmentObject var state: AppState
    @State private var step = 0

    /// The page "You're all set", and after it the page about the bug button until the person has seen it.
    private let doneStepIndex = 3
    private var lastStep: Int { PublikReport.stepDue ? doneStepIndex + 1 : doneStepIndex }

    var body: some View {
        VStack(spacing: 0) {
            stepContent
                .padding(.horizontal, 36)
                .padding(.top, 36)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            Divider()

            footer
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
        }
        .frame(width: 460, height: 560)
        .publikBugButton()
    }

    // MARK: Steps

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0:  welcomeStep
        case 1:  howItWorksStep
        case 2:  helperStep
        case doneStepIndex: doneStep
        default: feedbackStep
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 88, height: 88)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            Text("Welcome to Lidless")
                .font(.largeTitle.weight(.semibold))
            Text("Keep your Mac awake — even with the lid closed.")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("Perfect for letting coding agents, downloads, or builds keep running while you close the lid and carry your Mac around. `caffeinate` can't do this — Lidless can.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var howItWorksStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            header(symbol: "bolt.fill", title: "How it works")
            VStack(alignment: .leading, spacing: 16) {
                bullet("macbook", "Overrides the lid-close sleep that normally stops everything when you shut the lid.")
                bullet("thermometer.medium", "Auto-pauses if the Mac runs hot or the battery runs low — so it stays safe unattended.")
                bullet("shield.lefthalf.filled", "A watchdog restores normal sleep if Lidless ever quits or crashes, so your Mac can never get stuck awake.")
            }
            Label("Keep your Mac plugged in and ventilated under heavy use.", systemImage: "info.circle")
                .font(.callout)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
    }

    private var helperStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            header(symbol: "key.fill", title: "Skip the password prompts")
            Text("Install a small background helper so turning keep-awake on and off never asks for your admin password — and the safety watchdog can run.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            helperStatusBox

            Text("Optional — Lidless still works without it; it'll just ask for your password each time you toggle.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var helperStatusBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            if state.usingHelper {
                Label("Background helper installed and active.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else if state.helperNeedsApproval {
                Label("Approve Lidless under System Settings ▸ Login Items, then come back here.", systemImage: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Login Items to approve…") { state.installHelper() }
            } else {
                Button("Install background helper…") { state.installHelper() }
                    .buttonStyle(.borderedProminent)
            }

            if let err = state.lastError, !state.usingHelper {
                Text(err)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
    }

    private var doneStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            header(symbol: "checkmark.circle.fill", title: "You're all set")
                .onAppear { state.refreshMenuBarIconVisibility() }
            Text("Click the Lidless icon in the menu bar and flip **Keep awake with lid closed** whenever you need it. Safety options live in Settings.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if state.menuBarIconHidden {
                HiddenIconNotice()
            } else {
                Label("\(HotKeyManager.defaultDisplayName) opens the Lidless menu from anywhere.", systemImage: "keyboard")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Toggle("Launch Lidless at login", isOn: Binding(
                get: { state.launchAtLogin },
                set: { state.setLaunchAtLogin($0) }
            ))
            .toggleStyle(.switch)
            .padding(.top, 8)
        }
    }

    /// "Found a bug? Have an idea?" The words come from the module; the real button is at the top right of this window.
    private var feedbackStep: some View {
        let words = PublikReport.step
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: "ladybug")
                    .font(.system(size: 27))
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(BugButton.plain))
                    .overlay(Circle().strokeBorder(Color.primary.opacity(0.15)))
                    .accessibilityHidden(true)
                Text(words.title)
                    .font(.title.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            Text(words.text)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(words.answer)
                .font(.callout.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Button(words.send) { finish(sendFeedback: true) }
        }
        // Escape is "Got It" on this page, as on the card of the module.
        .background(Button("") { finish() }.keyboardShortcut(.cancelAction).focusable(false).opacity(0).accessibilityHidden(true))
        // Every way to close the window here counts as seen, the red button too.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
            if (note.object as? NSWindow)?.title == OnboardingController.title { feedbackSeen() }
        }
    }

    private func feedbackSeen() {
        PublikReport.stepSeen()
        step = doneStepIndex // the setup guide in Settings opens this window again
    }

    private func finish(sendFeedback: Bool = false) {
        if step > doneStepIndex { feedbackSeen() }
        state.completeOnboarding()
        if sendFeedback { PublikReport.present() }
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            Button("Back") {
                withAnimation { step -= 1 }
            }
            .disabled(step == 0)
            .opacity(step == 0 ? 0 : 1)

            Spacer()

            HStack(spacing: 6) {
                ForEach(0...lastStep, id: \.self) { i in
                    Circle()
                        .fill(i == step ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 7, height: 7)
                }
            }

            Spacer()

            Button(step < lastStep ? "Continue" : step > doneStepIndex ? PublikReport.step.ok : "Done") {
                if step >= lastStep {
                    finish()
                } else {
                    withAnimation { step += 1 }
                }
            }
            .keyboardShortcut(.defaultAction)
        }
    }

    // MARK: Helpers

    private func header(symbol: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 36))
                .foregroundStyle(.tint)
            Text(title)
                .font(.title.weight(.semibold))
        }
    }

    private func bullet(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 26)
            Text(text)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
