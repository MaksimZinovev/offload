import SwiftUI

/// Step 2 (Q21): the scope checkboxes only — the panel's Selected block
/// carries the count and the estimate (never shown twice here).
struct ScopeView: View {
    @ObservedObject var model: WizardModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Select photos to copy from device to destination folder")
            Toggle("The last \(WizardModel.recentPhotosLimit) photos", isOn: latestBinding)
            Toggle("This year", isOn: yearBinding(WizardModel.currentYear))
            ForEach([2025, 2024, 2023], id: \.self) { year in
                Toggle(String(year), isOn: yearBinding(year))
            }
        }
    }

    /// "The last N photos" (N from WizardModel.recentPhotosLimit) —
    /// preselected default, user-uncheckable.
    private var latestBinding: Binding<Bool> {
        Binding(
            get: { model.latestSelected },
            set: { model.setLatestSelected($0) }
        )
    }

    /// A year checkbox ("This year" is simply the current year's row).
    private func yearBinding(_ year: Int) -> Binding<Bool> {
        Binding(
            get: { model.selectedYears.contains(year) },
            set: { _ in model.toggleYear(year) }
        )
    }
}
