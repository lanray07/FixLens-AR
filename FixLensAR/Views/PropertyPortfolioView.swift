import SwiftUI
import SwiftData

struct PropertyPortfolioView: View {
    @Query(sort: \Appliance.createdAt) var appliances: [Appliance]
    @EnvironmentObject var store: SubscriptionStore
    @Environment(\.locale) var locale
    var body: some View {
        let copy = InspectionCopy(locale)
        let groups = Dictionary(grouping: appliances) { $0.propertyName ?? "" }
        List {
            if store.activePlan != .propertyProMonthly {
                NavigationLink("Property Pro", value: AppRoute.paywall)
            }
            NavigationLink(copy.add, value: AppRoute.scanner)
            ForEach(groups.keys.sorted(), id: \.self) { key in
                Section(key.isEmpty ? copy.device : key) {
                    ForEach(groups[key] ?? []) { item in
                        NavigationLink(value: AppRoute.appliance(item.id)) {
                            Label(item.modelPlaceholder, systemImage: item.applianceType.symbolName)
                        }
                    }
                }
            }
        }.navigationTitle(copy.site)
    }
}
