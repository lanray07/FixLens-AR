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
            if !groups.isEmpty { Text("Property Pro").font(.headline).foregroundStyle(.mint) }
            ForEach(groups.keys.sorted(), id: \.self) { key in
                Section(key.isEmpty ? copy.device : copy.site + " · " + key) {
                    ForEach(groups[key] ?? []) { item in
                        NavigationLink(value: AppRoute.appliance(item.id)) {
                            Label {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(copy.name(item.applianceType)).font(.headline)
                                    Text(item.modelPlaceholder).font(.subheadline).foregroundStyle(.secondary)
                                }.padding(.vertical, 8)
                            } icon: {
                                Image(systemName: item.applianceType.symbolName).font(.title2).foregroundStyle(.mint)
                            }
                        }
                    }
                }
            }
        }.navigationTitle(copy.site + " · " + copy.device)
    }
}
