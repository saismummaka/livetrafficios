import SwiftUI
import MapKit
import SwiftData

// MARK: - Zone Detail View

/// Displays a single zone's boundary on a map with monitoring controls
/// and traffic status dashboard.
struct ZoneDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let zone: TrafficZone

    @State private var viewModel = ZoneDetailViewModel()
    @State private var monitor = TrafficMonitorViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // MARK: Map Preview
                mapSection

                // MARK: Monitoring Toggle
                monitoringSection

                // MARK: Traffic Dashboard
                if zone.isMonitoring {
                    TrafficDashboardView(monitor: monitor, zone: zone)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .opacity
                        ))
                }

                // MARK: Zone Info
                infoSection
            }
            .padding()
        }
        .navigationTitle(zone.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        viewModel.startEditing(zone: zone)
                    } label: {
                        Label("Rename", systemImage: "pencil")
                    }
                    Button(role: .destructive) {
                        viewModel.showDeleteConfirmation = true
                    } label: {
                        Label("Delete Zone", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .symbolRenderingMode(.hierarchical)
                }
            }
        }
        .alert("Rename Zone", isPresented: $viewModel.isEditing) {
            TextField("Zone name", text: $viewModel.editedName)
            Button("Cancel", role: .cancel) { }
            Button("Save") {
                viewModel.saveName(for: zone, context: modelContext)
            }
        }
        .confirmationDialog(
            "Delete Zone",
            isPresented: $viewModel.showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                viewModel.deleteZone(zone, context: modelContext)
                dismiss()
            }
        } message: {
            Text("This will permanently delete \"\(zone.name)\" and stop any active monitoring.")
        }
        .onAppear {
            if zone.isMonitoring {
                monitor.startMonitoring(zone: zone, context: modelContext)
            }
        }
        .onDisappear {
            monitor.stopMonitoring()
        }
    }

    // MARK: - Map Section

    private var mapSection: some View {
        Map(position: .constant(viewModel.cameraPosition(for: zone))) {
            if zone.coordinates.count >= 3 {
                MapPolygon(coordinates: zone.coordinates)
                    .foregroundStyle(.accent.opacity(0.2))
                    .stroke(.accent, lineWidth: 2.5)
            }

            ForEach(Array(zone.coordinates.enumerated()), id: \.offset) { _, coord in
                Annotation("", coordinate: coord, anchor: .center) {
                    Circle()
                        .fill(.accent)
                        .frame(width: 10, height: 10)
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                }
            }
        }
        .mapStyle(.standard(elevation: .flat))
        .frame(height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .allowsHitTesting(false)
    }

    // MARK: - Monitoring Toggle Section

    private var monitoringSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Label("Traffic Monitoring", systemImage: "antenna.radiowaves.left.and.right")
                    .font(.headline)
                Text(zone.isMonitoring ? "Actively monitoring traffic" : "Monitoring is off")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { zone.isMonitoring },
                set: { _ in
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        viewModel.toggleMonitoring(
                            for: zone,
                            context: modelContext,
                            monitor: monitor
                        )
                    }
                }
            ))
            .labelsHidden()
        }
        .cardStyle()
    }

    // MARK: - Info Section

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Zone Details", systemImage: "info.circle")
                .font(.headline)

            LabeledContent("Vertices", value: "\(zone.vertices.count) points")
            LabeledContent("Created", value: zone.createdAt.formatted(date: .abbreviated, time: .shortened))

            if let updated = zone.lastUpdated {
                LabeledContent("Last Updated", value: updated.formatted(date: .abbreviated, time: .shortened))
            }
        }
        .cardStyle()
    }
}

#Preview {
    NavigationStack {
        ZoneDetailView(zone: {
            let zone = TrafficZone(name: "Downtown SF")
            return zone
        }())
    }
    .modelContainer(for: TrafficZone.self, inMemory: true)
}
