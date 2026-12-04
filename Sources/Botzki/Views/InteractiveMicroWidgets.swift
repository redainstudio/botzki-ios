import SwiftUI

public struct BotzkiCalculatorWidget: View {
    public let widget: BotzkiMicroWidget
    public let isDark: Bool

    @State private var units: Double
    @State private var cycleIndex: Int = 0
    @Environment(\.openURL) private var openURL

    public init(widget: BotzkiMicroWidget, isDark: Bool = false) {
        self.widget = widget
        self.isDark = isDark
        _units = State(initialValue: Double(widget.defaultUnits))
    }

    public var body: some View {
        let cycles = widget.billingCycles.isEmpty
            ? [BillingCycleOption(label: "Monthly", discount: 0)]
            : widget.billingCycles
        let selectedCycle = cycles[min(cycleIndex, cycles.count - 1)]
        let rawTotal = widget.basePrice + (units * widget.unitPrice)
        let discounted = rawTotal * (1.0 - selectedCycle.discount)

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("CALCULATOR")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(botzkiHex: "#0284c7"))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color(botzkiHex: "#0ea5e9").opacity(0.14))
                    .clipShape(Capsule())
                Spacer()
            }

            if let title = widget.title, !title.isEmpty {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }

            if cycles.count > 1 {
                HStack(spacing: 6) {
                    ForEach(Array(cycles.enumerated()), id: \.offset) { idx, cycle in
                        Button {
                            cycleIndex = idx
                        } label: {
                            Text(cycle.label)
                                .font(.system(size: 11, weight: .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(cycleIndex == idx ? Color(botzkiHex: "#0ea5e9") : Color.gray.opacity(0.14))
                                .foregroundColor(cycleIndex == idx ? .white : .primary)
                                .cornerRadius(7)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("\(Int(units)) \(widget.unitName)")
                        .font(.system(size: 12, weight: .medium))
                    Spacer()
                    Text("$\(Int(widget.unitPrice))/\(widget.unitName)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Slider(
                    value: $units,
                    in: Double(widget.minUnits)...Double(max(widget.minUnits + 1, widget.maxUnits)),
                    step: 1
                )
                .tint(Color(botzkiHex: "#0ea5e9"))
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("$\(String(format: "%.0f", discounted))/mo")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Color(botzkiHex: "#0284c7"))
                if selectedCycle.discount > 0 {
                    Text("$\(String(format: "%.0f", rawTotal))")
                        .font(.system(size: 12))
                        .strikethrough()
                        .foregroundColor(.secondary)
                }
            }

            if let ctaLabel = widget.ctaLabel, !ctaLabel.isEmpty {
                Button {
                    if let urlStr = widget.ctaUrl, let url = URL(string: urlStr) {
                        openURL(url)
                    }
                } label: {
                    Text(ctaLabel)
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(botzkiHex: "#0ea5e9"))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color(botzkiHex: "#0ea5e9").opacity(isDark ? 0.12 : 0.08))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(botzkiHex: "#0ea5e9").opacity(0.3), lineWidth: 1))
    }
}

public struct BotzkiSchedulerWidget: View {
    public let widget: BotzkiMicroWidget
    public let isDark: Bool
    public var onConfirm: ((String, String) -> Void)?

    @State private var selectedDateIdx = 0
    @State private var selectedSlotIdx = 0
    @State private var booked = false

    public init(widget: BotzkiMicroWidget, isDark: Bool = false, onConfirm: ((String, String) -> Void)? = nil) {
        self.widget = widget
        self.isDark = isDark
        self.onConfirm = onConfirm
    }

    public var body: some View {
        let dates = widget.availableDates.isEmpty ? ["Tomorrow"] : widget.availableDates
        let slots = widget.availableSlots.isEmpty ? ["09:00 AM"] : widget.availableSlots

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(widget.durationMinutes)m")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(botzkiHex: "#4f46e5"))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color(botzkiHex: "#6366f1").opacity(0.15))
                    .clipShape(Capsule())
                Text(widget.title ?? "Schedule a Call")
                    .font(.system(size: 13.5, weight: .semibold))
                Spacer()
            }

            if let desc = widget.description, !desc.isEmpty {
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            if booked {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    Text("Booked for \(dates[selectedDateIdx]) at \(slots[selectedSlotIdx]) (\(widget.timezone))")
                        .font(.system(size: 12, weight: .medium))
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.12))
                .cornerRadius(8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(dates.enumerated()), id: \.offset) { idx, d in
                            Button { selectedDateIdx = idx } label: {
                                Text(d)
                                    .font(.system(size: 11, weight: .medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selectedDateIdx == idx ? Color(botzkiHex: "#6366f1") : Color.gray.opacity(0.15))
                                    .foregroundColor(selectedDateIdx == idx ? .white : .primary)
                                    .cornerRadius(7)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(Array(slots.enumerated()), id: \.offset) { idx, slot in
                        Button { selectedSlotIdx = idx } label: {
                            Text(slot)
                                .font(.system(size: 11, weight: .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(selectedSlotIdx == idx ? Color(botzkiHex: "#6366f1") : Color.gray.opacity(0.15))
                                .foregroundColor(selectedSlotIdx == idx ? .white : .primary)
                                .cornerRadius(7)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button {
                    booked = true
                    onConfirm?(dates[selectedDateIdx], slots[selectedSlotIdx])
                } label: {
                    Text(widget.submitLabel)
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(botzkiHex: "#6366f1"))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color(botzkiHex: "#6366f1").opacity(isDark ? 0.12 : 0.08))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(botzkiHex: "#6366f1").opacity(0.3), lineWidth: 1))
    }
}

public struct BotzkiNpsWidget: View {
    public let widget: BotzkiMicroWidget
    public let isDark: Bool
    public var onRate: ((Int) -> Void)?

    @State private var selectedRating: Int?

    public init(widget: BotzkiMicroWidget, isDark: Bool = false, onRate: ((Int) -> Void)? = nil) {
        self.widget = widget
        self.isDark = isDark
        self.onRate = onRate
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(widget.question ?? "How was your experience?")
                .font(.system(size: 13, weight: .semibold))

            if let selectedRating {
                Text("Thanks for rating \(selectedRating)!")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.green)
            } else if widget.scaleType == "stars_5" {
                HStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { star in
                        Button {
                            selectedRating = star
                            onRate?(star)
                        } label: {
                            Image(systemName: "star.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.amberOrYellow)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 6) {
                    ForEach(1...10, id: \.self) { num in
                        Button {
                            selectedRating = num
                            onRate?(num)
                        } label: {
                            Text("\(num)")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Color.gray.opacity(0.16))
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if widget.minLabel != nil || widget.maxLabel != nil {
                HStack {
                    Text(widget.minLabel ?? "").font(.system(size: 10)).foregroundColor(.secondary)
                    Spacer()
                    Text(widget.maxLabel ?? "").font(.system(size: 10)).foregroundColor(.secondary)
                }
            }
        }
        .padding(12)
        .background(Color.orange.opacity(isDark ? 0.12 : 0.08))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange.opacity(0.3), lineWidth: 1))
    }
}

private extension Color {
    static var amberOrYellow: Color { Color(red: 245 / 255, green: 158 / 255, blue: 11 / 255) }
}

public struct BotzkiLeadCaptureWidget: View {
    public let leadCapture: BotzkiLeadCapture
    public let isDark: Bool
    public var onSubmit: ((String, String) async -> Void)?

    @State private var name = ""
    @State private var email = ""
    @State private var submitted: Bool
    @State private var errorMsg: String?

    public init(
        leadCapture: BotzkiLeadCapture,
        isDark: Bool = false,
        onSubmit: ((String, String) async -> Void)? = nil
    ) {
        self.leadCapture = leadCapture
        self.isDark = isDark
        self.onSubmit = onSubmit
        _submitted = State(initialValue: leadCapture.submitted)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(leadCapture.title ?? "Stay in touch")
                .font(.system(size: 13.5, weight: .semibold))
            if let desc = leadCapture.description, !desc.isEmpty {
                Text(desc).font(.system(size: 12)).foregroundColor(.secondary)
            }

            if submitted {
                Label("Details submitted. Thank you!", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.green)
            } else {
                TextField("Your name", text: $name)
                    .textFieldStyle(.roundedBorder)
                TextField("you@company.com", text: $email)
                    .textFieldStyle(.roundedBorder)
                if let errorMsg {
                    Text(errorMsg).font(.system(size: 11)).foregroundColor(.red)
                }
                Button {
                    let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard trimmedEmail.contains("@") else {
                        errorMsg = "Please enter a valid email."
                        return
                    }
                    errorMsg = nil
                    Task {
                        await onSubmit?(name.trimmingCharacters(in: .whitespacesAndNewlines), trimmedEmail)
                        submitted = true
                    }
                } label: {
                    Text("Submit")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(botzkiHex: "#0ea5e9"))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(isDark ? Color(white: 0.14) : Color(white: 0.96))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.25), lineWidth: 1))
    }
}
