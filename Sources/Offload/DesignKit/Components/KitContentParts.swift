import SwiftUI

// Content-column parts (design/KIT.md: Step header and pips, hairlines,
// build stamp).

struct KitHairline: View {
    var body: some View {
        Rectangle()
            .fill(Ink.divider)
            .frame(height: Metric.hairline)
    }
}

struct KitPips: View {
    let total: Int
    let current: Int

    var body: some View {
        HStack(spacing: Metric.pipGap) {
            ForEach(1...total, id: \.self) { pip in
                RoundedRectangle(cornerRadius: Metric.pipRadius)
                    .fill(Ink.accent)
                    .opacity(pip <= current ? 1 : 0)
                    .overlay {
                        if pip > current {
                            RoundedRectangle(cornerRadius: Metric.pipRadius)
                                .stroke(Ink.secondary, lineWidth: 1)
                        }
                    }
                    .frame(width: Metric.pipSize, height: Metric.pipSize)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(current) of \(total)")
    }
}

struct KitStepHeader: View {
    let title: String
    let step: Int
    let total: Int

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .kitType(KitType.pageTitle)
                .foregroundStyle(Ink.text)
                .lineLimit(1)
            Spacer(minLength: 8)
            KitPips(total: total, current: step)
        }
        .padding(.horizontal, Metric.contentPageMargin)
        .padding(.top, Metric.headerTop)
        .padding(.bottom, Metric.headerBottom)
    }
}

struct KitBuildStamp: View {
    let text: String

    var body: some View {
        Text(text)
            .kitType(KitType.stamp)
            .foregroundStyle(Ink.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
            .help(text)
    }
}
