// TransactionAssistant

import SwiftUI

/// Renders a single chat message bubble, styled by sender,
/// with an optional inline transaction table and debug panel for assistant responses.
struct MessageBubbleView: View {
    let message: ChatMessage
    let debugEnabled: Bool
    /// The live view model. When non-nil, disambiguation UI can be shown for the active turn.
    var viewModel: ChatViewModel? = nil
    /// True when this bubble is the active assistant placeholder for the current responding turn.
    var isActiveTurn: Bool = false

    private var isUser: Bool { message.sender == .user }

    var body: some View {
        HStack(alignment: .top) {
            if isUser { Spacer(minLength: 40) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 8) {
                // Text bubble
                Group {
                    if message.text.isEmpty && !isUser {
                        TypingIndicatorView()
                    } else {
                        Text(message.text.isEmpty ? "…" : message.text)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(isUser ? Color.accentColor : Color(.secondarySystemBackground))
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(.rect(cornerRadius: 18))

                // Category disambiguation — shown on the active turn when the model is waiting
                if !isUser, isActiveTurn, let request = viewModel?.pendingDisambiguation,
                   let viewModel {
                    DisambiguationView(request: request, viewModel: viewModel)
                }

                // Inline transaction table — only for assistant messages with results
                if !isUser && !message.transactions.isEmpty {
                    TransactionTableView(transactions: message.transactions)
                }

                // Debug panel — only for assistant messages when debug mode is on
                if !isUser && debugEnabled && !message.toolCalls.isEmpty {
                    DebugBubbleView(toolCalls: message.toolCalls)
                }
            }

            if !isUser { Spacer(minLength: 40) }
        }
    }
}

// MARK: - Category disambiguation

/// Shows candidate category buttons so the user can clarify an ambiguous query.
private struct DisambiguationView: View {
    let request: DisambiguationRequest
    let viewModel: ChatViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\"\(request.term)\" could refer to a few different categories. Which one did you mean?")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            FlowLayout(spacing: 8) {
                ForEach(request.candidates, id: \.self) { category in
                    Button(category) {
                        viewModel.resolveDisambiguation(category)
                    }
                    .buttonStyle(.bordered)
                    .tint(.accentColor)
                    .controlSize(.small)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

/// A simple flow layout that wraps its children onto new lines as needed.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = bounds.minX
        var y: CGFloat = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Inline transaction table

/// A compact table of transactions shown beneath an assistant response bubble.
private struct TransactionTableView: View {
    let transactions: [Transaction]

    @State private var isExpanded: Bool = true

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    private var sortedTransactions: [Transaction] {
        transactions.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row / toggle
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                HStack {
                    Text("\(transactions.count) transaction\(transactions.count == 1 ? "" : "s")")
                        .font(.caption)
                        .bold()
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider()
                    .padding(.horizontal, 8)

                ForEach(Array(sortedTransactions.enumerated()), id: \.element.id) { index, transaction in
                    VStack(spacing: 0) {
                        HStack(spacing: 8) {
                            // Date
                            Text(Self.dateFormatter.string(from: transaction.date))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .frame(width: 44, alignment: .leading)

                            // Merchant
                            Text(transaction.merchant)
                                .font(.caption)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            // Amount
                            Text(transaction.amount, format: .currency(code: "GBP"))
                                .font(.caption)
                                .bold()
                                .foregroundStyle(transaction.type == .credit ? .green : .primary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(index % 2 == 0 ? Color.clear : Color(.tertiarySystemBackground))

                        if index < sortedTransactions.count - 1 {
                            Divider()
                                .padding(.horizontal, 8)
                        }
                    }
                }
            }
        }
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Debug bubble

/// Shows the query parameters the model passed to each tool call for a given response.
private struct DebugBubbleView: View {
    let toolCalls: [ToolCallRecord]

    @State private var isExpanded: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header / toggle
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "ant")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    Text("Debug — \(toolCalls.count) tool call\(toolCalls.count == 1 ? "" : "s")")
                        .font(.caption)
                        .bold()
                        .foregroundStyle(.orange)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(.orange.opacity(0.7))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider()
                    .padding(.horizontal, 8)

                ForEach(toolCalls) { call in
                    VStack(alignment: .leading, spacing: 4) {
                        // Tool name
                        Text(call.toolName)
                            .font(.caption)
                            .bold()
                            .foregroundStyle(.orange)

                        // Operation (summarise only)
                        if let op = call.operation {
                            DebugRow(label: "operation", value: op)
                        }

                        // findMerchant — show search term and match count
                        if call.toolName == "findMerchant" {
                            DebugRow(label: "search", value: call.merchant ?? "—")
                            DebugRow(label: "matched", value: "\(call.resultCount) merchant\(call.resultCount == 1 ? "" : "s")")
                        // disambiguateCategory — show term, candidate count, and user's choice
                        } else if call.toolName == "disambiguateCategory" {
                            DebugRow(label: "term", value: call.rawCategory ?? "—")
                            DebugRow(label: "candidates", value: "\(call.resultCount)")
                            DebugRow(label: "chose", value: call.category ?? "—")
                        } else {
                            DebugRow(label: "type", value: call.transactionType ?? "any")

                            if let merchant = call.merchant {
                                DebugRow(label: "merchant", value: merchant)
                            }
                            // Always show category row so resolution is visible
                            let categoryDisplay: String = {
                                switch (call.rawCategory, call.category) {
                                case (nil, nil):
                                    return "none"
                                case (nil, let resolved?):
                                    return resolved
                                case (let raw?, nil):
                                    return "\(raw) → (no match)"
                                case (let raw?, let resolved?):
                                    return raw.lowercased() == resolved.lowercased()
                                        ? resolved
                                        : "\(raw) → \(resolved)"
                                }
                            }()
                            DebugRow(label: "category", value: categoryDisplay)
                            if let start = call.startDate {
                                DebugRow(label: "from", value: start)
                            }
                            if let end = call.endDate {
                                DebugRow(label: "to", value: end)
                            }
                            DebugRow(label: "matched", value: "\(call.resultCount) transaction\(call.resultCount == 1 ? "" : "s")")
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)

                    if call.id != toolCalls.last?.id {
                        Divider()
                            .padding(.horizontal, 8)
                    }
                }
            }
        }
        .background(Color.orange.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.orange.opacity(0.3), lineWidth: 1)
        )
        .clipShape(.rect(cornerRadius: 14))
    }
}

/// A single label/value row inside the debug bubble.
private struct DebugRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(width: 64, alignment: .trailing)
            Text(value)
                .font(.caption2)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Typing indicator

private struct TypingIndicatorView: View {
    @State private var isAnimating: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .frame(width: 6, height: 6)
                    .opacity(isAnimating ? 1.0 : 0.35)
                    .animation(
                        .easeInOut(duration: 0.6)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.2),
                        value: isAnimating
                    )
                    .padding(.vertical, 6)
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
}
