// TransactionAssistant

import SwiftUI

/// The main chat interface where users query their transactions.
struct ChatView: View {
    private let store: TransactionStore
    @State private var viewModel: ChatViewModel
    @State private var inputText: String = ""
    @State private var showingTransactions: Bool = false
    @State private var showingHistory: Bool = false
    @State private var chatHistory: [ChatHistoryEntry] = []
    @State private var debugEnabled: Bool = false
    @FocusState private var inputFocused: Bool

    init(store: TransactionStore) {
        self.store = store
        _viewModel = State(initialValue: ChatViewModel(store: store))
    }

    var body: some View {
        NavigationStack {
            if viewModel.modelAvailable {
                chatContent
            } else {
                UnavailableView()
                    .navigationTitle("Transaction Assistant")
            }
        }
    }

    // MARK: - Chat content

    private var chatContent: some View {
        VStack(spacing: 0) {
            messageList
            Divider()
            inputBar
        }
        .navigationTitle("Transaction Assistant")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("New Chat", systemImage: "plus.bubble") {
                    startNewChat()
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("History", systemImage: "clock.arrow.circlepath") {
                    showingHistory = true
                }
                .disabled(historyEntriesForDisplay.isEmpty)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Transactions", systemImage: "list.bullet.rectangle") {
                    showingTransactions = true
                }
            }
            ToolbarItem(placement: .topBarLeading) {
                Toggle(isOn: $debugEnabled) {
                    Label("Debug", systemImage: "ant")
                }
                .toggleStyle(.button)
                .tint(debugEnabled ? .orange : nil)
            }
        }
        .sheet(isPresented: $showingTransactions) {
            NavigationStack {
                TransactionListView(transactions: viewModel.fetchAllTransactions())
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { showingTransactions = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $showingHistory) {
            NavigationStack {
                ChatHistoryView(entries: historyEntriesForDisplay)
                    .navigationTitle("Chat History")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { showingHistory = false }
                        }
                    }
            }
        }
    }

    // MARK: - Message list

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    if viewModel.messages.isEmpty {
                        emptyStateView
                    } else {
                        ForEach(viewModel.messages) { message in
                            MessageBubbleView(
                                message: message,
                                debugEnabled: debugEnabled,
                                viewModel: viewModel,
                                isActiveTurn: viewModel.isResponding && message.id == viewModel.messages.last?.id
                            )
                            .padding(.horizontal)
                            .id(message.id)
                        }
                    }
                }
                .padding(.vertical)
            }
            .scrollIndicators(.hidden)
            .onChange(of: viewModel.messages.count) {
                if let lastID = viewModel.messages.last?.id {
                    withAnimation {
                        proxy.scrollTo(lastID, anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Empty state

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "sterlingsign.circle")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("Ask about your transactions")
                .font(.headline)

            VStack(alignment: .leading, spacing: 8) {
                SuggestionChip(text: "How much do I spend on groceries per month?")
                SuggestionChip(text: "How many times did I buy from Amazon last week?")
                SuggestionChip(text: "What's my total spend on subscriptions?")
                SuggestionChip(text: "What was my biggest single expense?")
            }
            .padding(.top)
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Input bar

    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Ask about your transactions…", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .focused($inputFocused)
                .onSubmit { submitMessage() }

            Button("Send", systemImage: "arrow.up.circle.fill") {
                submitMessage()
            }
            .labelStyle(.iconOnly)
            .font(.title2)
            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isResponding)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.background)
    }

    // MARK: - Actions

    private func submitMessage() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !viewModel.isResponding else { return }
        inputText = ""
        Task {
            await viewModel.send(trimmed)
        }
    }

    private var historyEntriesForDisplay: [ChatHistoryEntry] {
        var entries = chatHistory
        if !viewModel.messages.isEmpty {
            entries.insert(ChatHistoryEntry(messages: viewModel.messages, isCurrent: true), at: 0)
        }
        return entries
    }

    private func startNewChat() {
        let messages = viewModel.messages
        if !messages.isEmpty {
            chatHistory.insert(ChatHistoryEntry(messages: messages), at: 0)
        }
        viewModel = ChatViewModel(store: store)
        inputText = ""
        inputFocused = false
    }
}

// MARK: - Suggestion chip

/// A tappable suggestion pill shown in the empty state.
struct SuggestionChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemBackground))
            .foregroundStyle(.secondary)
            .clipShape(.rect(cornerRadius: 16))
    }
}

// MARK: - Chat history

private struct ChatHistoryEntry: Identifiable {
    let id: UUID = UUID()
    let startedAt: Date
    let messages: [ChatMessage]
    let isCurrent: Bool

    init(messages: [ChatMessage], isCurrent: Bool = false) {
        self.messages = messages
        self.startedAt = messages.first?.date ?? .now
        self.isCurrent = isCurrent
    }

    var firstQuestion: String {
        messages.first(where: { $0.sender == .user })?.text ?? "Conversation"
    }
}

private struct ChatHistoryView: View {
    let entries: [ChatHistoryEntry]

    var body: some View {
        Group {
            if entries.isEmpty {
                ContentUnavailableView("No chats yet", systemImage: "clock.arrow.circlepath")
            } else {
                List(entries) { entry in
                    NavigationLink {
                        ChatHistoryDetailView(entry: entry)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.firstQuestion)
                                .font(.headline)
                                .lineLimit(1)
                            HStack(spacing: 8) {
                                if entry.isCurrent {
                                    Text("Current")
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color(.secondarySystemBackground))
                                        .clipShape(.capsule)
                                }
                                Text(entry.startedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct ChatHistoryDetailView: View {
    let entry: ChatHistoryEntry

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(entry.messages) { message in
                    MessageBubbleView(message: message, debugEnabled: false)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Conversation")
        .navigationBarTitleDisplayMode(.inline)
    }
}
