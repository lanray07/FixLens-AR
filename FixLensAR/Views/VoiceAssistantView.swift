import SwiftUI
import AVFoundation
import SwiftData

struct VoiceAssistantView: View {
    @Environment(\.locale) var locale
    @Query(sort: \Appliance.createdAt) var items: [Appliance]
    @Query(sort: \MaintenanceTask.dueDate) var tasks: [MaintenanceTask]
    @State var search = ""
    @State private var speaker = AVSpeechSynthesizer()
    @AppStorage("voiceResponsesEnabled") var enabled = true
    var body: some View {
        let copy = InspectionCopy(locale)
        List {
            Section {
                Toggle("Read aloud", isOn: $enabled)
                TextField(copy.model, text: $search)
            } footer: { Text("Type or use keyboard dictation to find a model. Tap the speaker to hear its next check.") }
            ForEach(items.filter { search.isEmpty || $0.modelPlaceholder.localizedCaseInsensitiveContains(search) }) { item in
                let next = tasks.first { $0.applianceId == item.id && !$0.completed }
                let line = item.modelPlaceholder + " · " + (next.map { $0.title + " " + $0.dueDate.formatted(date: .long, time: .omitted) } ?? copy.history)
                HStack {
                    NavigationLink(line, value: AppRoute.appliance(item.id))
                    if enabled {
                        Button {
                            speaker.stopSpeaking(at: .immediate)
                            let utterance = AVSpeechUtterance(string: line)
                            utterance.voice = AVSpeechSynthesisVoice(language: locale.identifier.replacingOccurrences(of: "_", with: "-"))
                            speaker.speak(utterance)
                        } label: { Image(systemName: "speaker.wave.2.fill") }
                        .buttonStyle(.borderless).accessibilityLabel("Read aloud")
                    }
                }
            }
            NavigationLink(copy.add, value: AppRoute.scanner)
        }
        .navigationTitle(copy.check)
        .onChange(of: enabled) { speaker.stopSpeaking(at: .immediate) }
        .onDisappear { speaker.stopSpeaking(at: .immediate) }
    }
}
