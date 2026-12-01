import SwiftUI

/// Fake but well-formed card details (simulated, not a real card network).
enum CardNumber {
    /// Stable 16-digit number for a card: starts with 7 (no real card network), ends with
    /// `last4`, and passes the Luhn check like a real number.
    static func full(for card: Card) -> String {
        var seed = card.id.uuidString.unicodeScalars.compactMap { Int(String($0), radix: 16) }
        if seed.isEmpty { seed = [7] }
        // 7 + 10 digits from the id + 1 check digit + ... we need last4 at the end, so the
        // check digit goes in position 11 (0-based) and is chosen to make the whole number valid.
        var digits = [7] + (0..<10).map { seed[$0 % seed.count] % 10 }
        let tail = card.last4.compactMap { $0.wholeNumberValue }
        let last4 = tail.count == 4 ? tail : [0, 0, 0, 0]
        for check in 0...9 where luhnValid(digits + [check] + last4) {
            digits.append(check)
            break
        }
        let all = (digits + last4).map(String.init).joined()
        return stride(from: 0, to: 16, by: 4).map { i in
            let start = all.index(all.startIndex, offsetBy: i)
            return String(all[start..<all.index(start, offsetBy: 4)])
        }.joined(separator: " ")
    }

    static func cvv(for card: Card) -> String {
        let sum = card.last4.compactMap { $0.wholeNumberValue }.reduce(0, +)
        return String(format: "%03d", (sum * 37 + 101) % 1000)
    }

    private static func luhnValid(_ digits: [Int]) -> Bool {
        var sum = 0
        for (index, digit) in digits.reversed().enumerated() {
            if index % 2 == 1 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        return sum % 10 == 0
    }

    /// Cards print names in Latin capitals: "Саркис Демирджиян" -> "SARKIS DEMIRDZHIYAN".
    static func holderName(_ name: String) -> String {
        // Bulgarian rules (Щ -> SHT, Ж -> ZH, Я -> YA); "ъ" is written as "a" on Bulgarian documents.
        let latin = (name.applyingTransform(StringTransform("Bulgarian-Latin/BGN"), reverse: false)
                     ?? name.applyingTransform(.toLatin, reverse: false) ?? name)
            .replacingOccurrences(of: "ŭ", with: "a")
            .replacingOccurrences(of: "Ŭ", with: "A")
        let plain = latin.applyingTransform(.stripDiacritics, reverse: false) ?? latin
        return plain.uppercased()
    }
}

/// The approved Noir Platinum card (2026-11-30): real card proportions, brushed silver metal,
/// engraved lines and N emblem, no chip, full number, holder name in widened Marcellus.
struct PlatinumCard: View {
    let number: String
    let holder: String
    let expiry: String
    var tier: String = "PLATINUM"
    var isFrozen: Bool = false
    /// Where the light falls, roughly -1...1 on each axis (phone tilt or drag).
    var shine: CGPoint = .zero
    /// Virtual cards are graphite with silk lines and a silver edge (approved 2026-11-30).
    var isGraphite: Bool = false

    /// ISO card size 85.60 × 53.98 mm.
    static let aspect: CGFloat = 85.60 / 53.98
    private var ink: Color { isGraphite ? Color(white: 0.86) : Color(red: 0.11, green: 0.11, blue: 0.12) }
    /// Engraved text: dark grey on platinum, light silver on graphite.
    private var textInk: Color { isGraphite ? Color(white: 0.84) : Color(red: 0.16, green: 0.17, blue: 0.19) }

    /// Soft specular band plus a faint hot spot that slide across the metal with `shine`.
    private func shineLayer(width w: CGFloat, height h: CGFloat) -> some View {
        let x = max(-1, min(1, shine.x))
        let y = max(-1, min(1, shine.y))
        return ZStack {
            Rectangle()
                .fill(LinearGradient(colors: [.clear, .white.opacity(0.45), .clear],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(width: w * 0.35, height: h * 2.2)
                .rotationEffect(.degrees(30))   // leans like a "/" (about -30 degrees)
                .position(x: w * (0.3 + 0.35 * x), y: h * (0.4 + 0.1 * y))
                .blendMode(.plusLighter)
            RadialGradient(colors: [.white.opacity(0.22), .clear],
                           center: UnitPoint(x: 0.3 + 0.3 * x, y: 0.3 + 0.3 * y),
                           startRadius: 0, endRadius: w * 0.3)
                .blendMode(.plusLighter)
        }
        .frame(width: w, height: h)
        .animation(.easeOut(duration: 0.25), value: shine)
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .topLeading) {
                if isGraphite {
                    GraphiteSurface()
                    // Big N in the middle, raised out of the graphite.
                    NoirMark(color: Color(white: 0.17), shade: Color(white: 0.30))
                        .frame(width: w * 0.6)
                        // Grey edge all around, like the silver one (2026-11-30).
                        .shadow(color: Color(white: 0.42), radius: 0, x: 1, y: 0)
                        .shadow(color: Color(white: 0.42), radius: 0, x: -1, y: 0)
                        .shadow(color: Color(white: 0.42), radius: 0, x: 0, y: 1)
                        .shadow(color: Color(white: 0.42), radius: 0, x: 0, y: -1)
                        .shadow(color: .black.opacity(0.85), radius: 2, x: 0, y: 2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    shineLayer(width: w, height: geo.size.height)
                        .opacity(0.35)
                        .allowsHitTesting(false)
                } else {
                    PlatinumSurface()

                    shineLayer(width: w, height: geo.size.height)
                        .allowsHitTesting(false)

                    // Big N with a grey edge so it stands out of the metal (2026-11-30).
                    NoirMark(color: Color(white: 0.9), shade: Color(white: 0.8))
                        .frame(width: w * 0.6)
                        .shadow(color: Color(white: 0.52), radius: 0, x: 1, y: 0)
                        .shadow(color: Color(white: 0.52), radius: 0, x: -1, y: 0)
                        .shadow(color: Color(white: 0.52), radius: 0, x: 0, y: 1)
                        .shadow(color: Color(white: 0.52), radius: 0, x: 0, y: -1)
                        .shadow(color: .black.opacity(0.18), radius: 2, x: 1, y: 2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .center) {
                        NoirWordmark(height: w * 0.036, color: ink)
                        Spacer()
                        Text(tier)
                            .font(.custom(NoirFont.family, size: w * 0.024).weight(.medium))
                            .tracking(w * 0.008)
                            .foregroundStyle(ink.opacity(0.7))
                    }
                    HStack {
                        Spacer()
                        Image(systemName: "wave.3.right")
                            .font(.system(size: w * 0.045, weight: .regular))
                            .foregroundStyle(ink.opacity(0.8))
                    }
                    .padding(.top, w * 0.09)

                    Spacer()

                    // Same widened Marcellus as the name (approved 2026-11-30).
                    Text(number)
                        .font(.custom("Marcellus", size: w * 0.046))
                        .tracking(w * 0.004)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(maxWidth: w * 0.87 / 1.12, alignment: .leading)
                        .scaleEffect(x: 1.12, y: 1, anchor: .leading)
                        .foregroundStyle(textInk)
                        .engraved(dark: isGraphite)

                    HStack(alignment: .lastTextBaseline) {
                        Text(holder)
                            .font(.custom("Marcellus", size: w * 0.038))
                            .tracking(w * 0.002)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)   // long names shrink instead of hitting the date
                            .frame(maxWidth: w * 0.55, alignment: .leading)
                            .scaleEffect(x: 1.3, y: 1, anchor: .leading)
                            .frame(width: w * 0.72, alignment: .leading)
                            .foregroundStyle(textInk)
                            .engraved(dark: isGraphite)
                        Spacer()
                        Text(expiry)
                            .font(.custom("Marcellus", size: w * 0.032))
                            .tracking(w * 0.006)
                            .foregroundStyle(ink.opacity(0.8))
                            .engraved(dark: isGraphite)
                    }
                    .padding(.top, w * 0.03)
                }
                .padding(.horizontal, w * 0.065)
                .padding(.vertical, w * 0.055)

                if isFrozen {
                    Color.black.opacity(0.5)
                    Image(systemName: "snowflake")
                        .font(.system(size: w * 0.13, weight: .light))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            if isGraphite {
                // Polished silver edge with a thin dark line inside it.
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Color(white: 0.92), Color(white: 0.55),
                                                          Color(white: 0.85), Color(white: 0.5)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                                  lineWidth: 2)
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.black.opacity(0.6), lineWidth: 1)
                    .padding(2)
            } else {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(.white.opacity(0.35), lineWidth: 0.8)
            }
        }
        .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Карта Noir \(tier), завършваща на \(number.suffix(4))\(isFrozen ? ", замразена" : "")")
    }
}

/// Brushed silver with fine engraved ellipses.
private struct PlatinumSurface: View {
    var body: some View {
        ZStack {
            LinearGradient(stops: [
                .init(color: Color(red: 0.79, green: 0.80, blue: 0.82), location: 0),
                .init(color: Color(red: 0.93, green: 0.94, blue: 0.95), location: 0.3),
                .init(color: Color(red: 0.72, green: 0.74, blue: 0.76), location: 0.55),
                .init(color: Color(red: 0.89, green: 0.90, blue: 0.91), location: 0.75),
                .init(color: Color(red: 0.68, green: 0.70, blue: 0.72), location: 1)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)

            Canvas { context, size in
                // Brushed metal: thin vertical hairlines.
                var x: CGFloat = 0
                while x < size.width {
                    let rect = CGRect(x: x, y: 0, width: 0.5, height: size.height)
                    context.fill(Path(rect), with: .color(.white.opacity(0.08)))
                    x += 2
                }
                // Engraved guilloche ellipses.
                let center = CGPoint(x: size.width * 0.77, y: size.height * 0.52)
                for i in 0..<34 {
                    let r = size.width * (0.09 + CGFloat(i) * 0.021)
                    let rect = CGRect(x: center.x - r * 1.6, y: center.y - r, width: r * 3.2, height: r * 2)
                    context.stroke(Path(ellipseIn: rect), with: .color(.black.opacity(0.08)), lineWidth: 0.6)
                }
            }
        }
    }
}

/// Dark graphite with the fine white silk lines from the app background (approved 2026-11-30).
private struct GraphiteSurface: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.13), Color(white: 0.065)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                let W = size.width, H = size.height
                let lines = 46
                for i in 0..<lines {
                    let u = CGFloat(i) / CGFloat(lines - 1)
                    var path = Path()
                    path.move(to: CGPoint(x: -0.05 * W, y: (1.1 - u * 0.15) * H))
                    path.addCurve(to: CGPoint(x: 1.05 * W, y: (0.15 + u * 0.26) * H),
                                  control1: CGPoint(x: 0.28 * W, y: (0.74 - u * 0.33) * H),
                                  control2: CGPoint(x: 0.51 * W, y: (-0.07 + u * 0.59) * H))
                    let alpha = 0.05 + 0.22 * pow(1 - u, 1.3)
                    context.stroke(path, with: .color(.white.opacity(alpha)), lineWidth: 0.5)
                }
            }
        }
    }
}

private extension View {
    /// Light edge below and dark edge above, so text looks pressed into the metal.
    /// `dark`: on graphite the light comes from above, so the dark edge goes on top.
    func engraved(dark: Bool = false) -> some View {
        shadow(color: dark ? .black.opacity(0.8) : .white.opacity(0.7), radius: 0, x: 0, y: dark ? -1 : 1)
            .shadow(color: dark ? .white.opacity(0.08) : .black.opacity(0.15), radius: 0, x: 0, y: dark ? 0.5 : -0.5)
    }
}

#Preview {
    PlatinumCard(number: "7412 0583 9921 4821", holder: "DEMIRDJIAN", expiry: "12/29")
        .padding(20)
        .background(.black)
}

#Preview("Graphite") {
    PlatinumCard(number: "7023 5518 9042 4821", holder: "DEMIRDJIAN", expiry: "12/29",
                 tier: "VIRTUAL", isGraphite: true)
        .padding(20)
        .background(.black)
}
