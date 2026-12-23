import SwiftUI
import SwingCore

struct EntryDetailPanel: View {
    let entry: MoodEntry
    /// Search words to highlight in the title and note (empty when not searching).
    var highlightTerms: [EntrySearch.Term] = []
    var onClose: () -> Void
    var onDelete: (() -> Void)?
    var onUpdate: ((MoodEntry) -> Void)?
    var onPrevious: (() -> Void)?
    var onNext: (() -> Void)?
    var onAutoTag: (() -> Void)?
    /// True while the model is tagging this entry.
    var isAutoTagging = false
    /// True while the tagger is busy with anything (another entry or a full pass).
    var autoTagDisabled = false
    /// Marks or unmarks the entry's day as a period start (PMDD lens only).
    var onPeriodStartChange: ((Date, Bool) -> Void)?
    /// True while a field is being edited. The window's Escape handler runs before the panel's own, so it reads
    /// this to end the edit (by setting it to false) instead of closing the panel.
    var isEditing: Binding<Bool> = .constant(false)

    @State private var editingField: EditField?
    @State private var draftMood: String = ""
    @State private var draftFlavour: String = ""
    @State private var draftTitle: String = ""
    @State private var draftNote: String = ""
    @State private var draftTags: [MoodTag] = []
    @FocusState private var panelFocused: Bool
    @AppStorage(Lens.storageKey) private var lens: Lens = .none
    @Environment(\.cycleCalendar) private var cycle

    private enum EditField: Equatable { case mood, flavour, title, note, tags }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        return f
    }()

    private var moodLabel: String {
        MoodState.label(mood: entry.mood, flavour: entry.flavour, lens: lens, cycle: cycle.position(of: entry.day()))
    }

    private var searchNames: [String] {
        MoodState.searchNames(mood: entry.mood, lens: lens, cycle: cycle.position(of: entry.day()))
    }

    private var flavourLabel: String {
        MoodScale.flavourLabel(entry.flavour)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            if editingField == .note {
                content
            } else {
                ScrollView {
                    content
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(GlassPanelModifier())
        .shadow(color: .black.opacity(0.25), radius: 20, x: 4, y: 0)
        .focusable()
        .focused($panelFocused)
        .focusEffectDisabled()
        .onAppear { panelFocused = true }
        .onChange(of: entry.id) { _, _ in
            // Drop an unfinished edit, or committing it would write this entry's draft into the newly selected one.
            editingField = nil
            panelFocused = true
        }
        .onChange(of: editingField) { _, newField in
            isEditing.wrappedValue = newField != nil
            if newField == nil { panelFocused = true }
        }
        .onChange(of: isEditing.wrappedValue) { _, editing in
            if !editing { editingField = nil }
        }
        .onDisappear { isEditing.wrappedValue = false }
        .onExitCommand {
            if editingField != nil {
                editingField = nil
            } else {
                onClose()
            }
        }
        .onKeyPress(.upArrow) {
            guard editingField == nil else { return .ignored }
            onPrevious?()
            return .handled
        }
        .onKeyPress(.downArrow) {
            guard editingField == nil else { return .ignored }
            onNext?()
            return .handled
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            headerTopRow
            if editingField == .tags {
                tagEditor
            } else {
                tagChips
            }
        }
        .padding(16)
    }

    private var headerTopRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.dateFormatter.string(from: entry.timestamp))
                    .font(.system(size: 13, weight: .semibold))
                Text(Self.timeFormatter.string(from: entry.timestamp))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if let onAutoTag {
                Button(action: onAutoTag) {
                    Label(isAutoTagging ? "Tagging…" : "Auto-tag", systemImage: "sparkles")
                        .font(.system(size: 11, weight: .medium))
                }
                .modifier(GlassButtonModifier())
                .controlSize(.small)
                .disabled(autoTagDisabled || editingField == .tags)
                .help(entry.moodTags.isEmpty ? "Tag this entry with the on-device model"
                      : entry.hasManualTags ? "Replace the tags you picked with the on-device model's"
                      : "Re-tag this entry with the on-device model")
            }
            if let onUpdate {
                Button {
                    var updated = entry
                    updated.isFavourite.toggle()
                    onUpdate(updated)
                } label: {
                    FavouriteStar(isFilled: entry.isFavourite)
                        .font(.system(size: 14))
                }
                .buttonStyle(.plain)
                .help(entry.isFavourite ? "Remove from favourites" : "Mark as a favourite day")
                .accessibilityLabel(entry.isFavourite ? "Remove from favourites" : "Mark as a favourite day")
            }
            if let onDelete {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundStyle(.red.opacity(0.7))
                }
                .buttonStyle(.plain)
            }
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(MoodColor.color(mood: entry.mood, flavour: entry.flavour))
                    .frame(width: 6, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(EntrySearch.highlighted(moodLabel, terms: EntrySearch.nameTerms(highlightTerms, names: searchNames)))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(MoodColor.color(mood: entry.mood, flavour: entry.flavour))

                    HStack(spacing: 8) {
                        moodField
                        Text("·").foregroundStyle(.quaternary)
                        flavourField
                    }
                }
            }

            if lens == .pmdd, let onPeriodStartChange {
                Toggle("Period started on this day", isOn: Binding(
                    get: { cycle.isStart(entry.day()) },
                    set: { onPeriodStartChange(entry.day(), $0) }
                ))
                .toggleStyle(.checkbox)
                .font(.system(size: 12))
            }

            titleField

            noteField
        }
        .padding(16)
    }

    // MARK: - Editable fields

    @ViewBuilder
    private var moodField: some View {
        if editingField == .mood {
            HStack(spacing: 2) {
                Text("Mood ")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                TextField("", text: $draftMood)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 30)
                    .onSubmit { commitMood() }
                    .onExitCommand { editingField = nil }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.tankSurface))
        } else {
            Text("Mood \(MoodScale.format(entry.mood))")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .onTapGesture(count: 2) {
                    draftMood = MoodScale.format(entry.mood)
                    editingField = .mood
                }
        }
    }

    @ViewBuilder
    private var flavourField: some View {
        if editingField == .flavour {
            HStack(spacing: 2) {
                Text("Flavour ")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                TextField("", text: $draftFlavour)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 55)
                    .onSubmit { commitFlavour() }
                    .onExitCommand { editingField = nil }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.tankSurface))
        } else {
            Text("Flavour \(flavourLabel) · \(String(format: "%.2f", entry.flavour))")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .onTapGesture(count: 2) {
                    // The number, not the label: committing "calm" unchanged would snap 0.30 to 0.
                    draftFlavour = String(format: "%.2f", entry.flavour)
                    editingField = .flavour
                }
        }
    }

    /// The header's tags; double-click to edit them (not while the model is tagging this entry).
    private var tagChips: some View {
        Group {
            if entry.moodTags.isEmpty {
                Text("No tags")
                    .font(.system(size: 12))
                    .foregroundStyle(.quaternary)
            } else {
                HStack(spacing: 6) {
                    MoodTagChips(tags: entry.moodTags, fontSize: 12, highlightTerms: highlightTerms)
                    if entry.hasManualTags {
                        Image(systemName: "hand.point.up.left")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .help("Tags picked by hand. Auto-tag all leaves them as they are.")
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            guard !isAutoTagging else { return }
            draftTags = entry.moodTags
            editingField = .tags
        }
    }

    /// Remove tags or add more from the closed vocabulary, up to `TagPrompt.maxTags`.
    private var tagEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                ForEach(draftTags) { tag in
                    MoodTagChip(tag: tag, fontSize: 12) {
                        draftTags.removeAll { $0 == tag }
                    }
                }
                if draftTags.count < TagPrompt.maxTags {
                    Menu {
                        ForEach(Array(MoodTag.groups.enumerated()), id: \.offset) { index, group in
                            if index > 0 { Divider() }
                            ForEach(group.filter { !draftTags.contains($0) }) { tag in
                                Button(tag.rawValue) { draftTags.append(tag) }
                            }
                        }
                    } label: {
                        Label("Add tag", systemImage: "plus")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
                Spacer(minLength: 8)
                Button {
                    commitTags()
                } label: {
                    Text("Done")
                        .font(.system(size: 11, weight: .medium))
                }
                .modifier(GlassButtonModifier())
                .controlSize(.small)
            }
            Text("Up to \(TagPrompt.maxTags) tags. Tags you pick by hand are kept when you auto-tag all entries.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.tankSurface))
    }

    @ViewBuilder
    private var titleField: some View {
        let title = entry.title ?? ""
        if editingField == .title {
            TextField("Title", text: $draftTitle)
                .textFieldStyle(.plain)
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.tankSurface))
                .onSubmit { commitTitle() }
                .onExitCommand { editingField = nil }
        } else if !title.isEmpty {
            Text(highlighted(title))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onTapGesture(count: 2) {
                    draftTitle = title
                    editingField = .title
                }
        } else {
            Text("No title")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.quaternary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onTapGesture(count: 2) {
                    draftTitle = ""
                    editingField = .title
                }
        }
    }

    @ViewBuilder
    private var noteField: some View {
        let note = entry.note ?? ""
        if editingField == .note {
            VStack(spacing: 8) {
                TextEditor(text: $draftNote)
                    .font(.system(size: 13))
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.tankSurface))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                HStack {
                    Spacer()
                    Button {
                        commitNote()
                    } label: {
                        Text("Done")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .modifier(GlassButtonModifier())
                    .controlSize(.small)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !note.isEmpty {
            Text(highlighted(note))
                .font(.system(size: 13))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    draftNote = note
                    editingField = .note
                }
        } else {
            Text("No note")
                .font(.system(size: 13))
                .foregroundStyle(.quaternary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onTapGesture(count: 2) {
                    draftNote = ""
                    editingField = .note
                }
        }
    }

    /// Returns title or note text with the search words that look there highlighted.
    private func highlighted(_ text: String) -> AttributedString {
        EntrySearch.highlighted(text, terms: EntrySearch.textTerms(highlightTerms))
    }

    // MARK: - Commit

    /// Parses the draft mood string, validates it's within the allowed range, and pushes the update to the parent.
    private func commitMood() {
        guard let newMood = Double(draftMood),
              MoodScale.range.contains(newMood) else { editingField = nil; return }
        var updated = entry
        updated.mood = newMood
        onUpdate?(updated)
        editingField = nil
    }

    /// Parses the draft flavour from a label ("calm"/"normal"/"irritable") or numeric string and pushes the update.
    private func commitFlavour() {
        let input = draftFlavour.trimmingCharacters(in: .whitespaces).lowercased()
        var newFlavour: Double?
        switch input {
        case "calm": newFlavour = 0.0
        case "normal": newFlavour = 0.5
        case "irritable": newFlavour = 1.0
        default: newFlavour = Double(input)
        }
        guard let val = newFlavour, (0...1).contains(val) else { editingField = nil; return }
        var updated = entry
        updated.flavour = val
        onUpdate?(updated)
        editingField = nil
    }

    /// Saves the edited title (or nil if empty) and exits editing mode.
    private func commitTitle() {
        var updated = entry
        updated.title = draftTitle.isEmpty ? nil : draftTitle
        commitText(updated)
    }

    /// Saves the edited note (or nil if empty) and exits editing mode.
    private func commitNote() {
        var updated = entry
        updated.note = draftNote.isEmpty ? nil : draftNote
        commitText(updated)
    }

    /// Pushes a title or note edit. Changed text leaves the tags in place but marks model tags as out of date,
    /// so "Auto-tag all" picks the entry up again. Tags picked by hand stay theirs.
    private func commitText(_ updated: MoodEntry) {
        var updated = updated
        if (updated.title != entry.title || updated.note != entry.note) && !entry.hasManualTags {
            updated.tagModelVersion = nil
        }
        onUpdate?(updated)
        editingField = nil
    }

    /// Saves the edited tags as picked by hand. Removing every tag leaves the entry untagged, so
    /// "Auto-tag all" can tag it again.
    private func commitTags() {
        if draftTags != entry.moodTags {
            var updated = entry
            updated.tags = draftTags.map(\.rawValue)
            updated.tagModelVersion = draftTags.isEmpty ? nil : MoodEntry.manualTagVersion
            onUpdate?(updated)
        }
        editingField = nil
    }
}

/// Applies a glass effect panel on macOS 26+, falling back to ultra-thin material with rounded corners.
private struct GlassPanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content
                .glassEffect(.regular, in: .rect(cornerRadius: 16))
        } else {
            content
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

#Preview {
    EntryDetailPanel(
        entry: MoodEntry(id: 1, mood: 72, flavour: 0.3, title: "Great morning", note: "Had a great morning, went for a run and felt really energized.", timestamp: Date()),
        onClose: {}
    )
    .frame(height: 500)
}
