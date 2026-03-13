import SwiftUI
import SwiftData

// MARK: - Zone List View

/// Main screen displaying all saved traffic zones in a polished list format.
struct ZoneListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TrafficZone.createdAt, order: .reverse) private var zones: [TrafficZone]

    @State private var viewModel = ZoneListViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if zones.isEmpty {
                    emptyStateView
                } else {
                    zoneList
                }
            }
            .navigationTitle("Traffic Zones")
            .searchable(text: $viewModel.searchText, prompt: "Search zones")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        viewModel.showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingCreateSheet) {
                MapDrawingView()
            }
            .confirmationDialog(
                "Delete Zone",
                isPresented: $viewModel.showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    viewModel.performDelete(from: modelContext)
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                if let zone = viewModel.zoneToDelete {
                    Text("Are you sure you want to delete \"\(zone.name)\"? This cannot be undone.")
                }
            }
        }
    }

    // MARK: - Subviews

    private var zoneList: some View {
        List {
            ForEach(viewModel.filteredZones(zones), id: \.id) { zone in
                NavigationLink(value: zone) {
                    ZoneRowView(zone: zone)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        viewModel.confirmDelete(zone)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationDestination(for: TrafficZone.self) { zone in
            ZoneDetailView(zone: zone)
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("No Zones", systemImage: "map")
        } description: {
            Text("Create your first traffic monitoring zone by tapping the + button.")
        } actions: {
            Button {
                viewModel.showingCreateSheet = true
            } label: {
                Text("Create Zone")
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

// MARK: - Zone Row View

/// A single row in the zone list showing name, status, and vertex count.
struct ZoneRowView: View {
    let zone: TrafficZone

    var body: some View {
        HStack(spacing: 14) {
            // Severity indicator
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(zone.lastSeverity.backgroundTint)
                    .frame(width: 44, height: 44)
                Image(systemName: zone.lastSeverity.systemImage)
                    .font(.title3)
                    .foregroundStyle(zone.lastSeverity.swiftUIColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(zone.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    if zone.isMonitoring {
                        Label("Monitoring", systemImage: "antenna.radiowaves.left.and.right")
                            .font(.caption)
                            .foregroundStyle(.accent)
                    } else {
                        Text("\(zone.vertices.count) points")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let updated = zone.lastUpdated {
                        Text("·")
                            .foregroundStyle(.secondary)
                        Text(updated, style: .relative)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if zone.isMonitoring {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ZoneListView()
        .modelContainer(for: TrafficZone.self, inMemory: true)
}
