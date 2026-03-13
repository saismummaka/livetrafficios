import SwiftUI
import MapKit
import SwiftData

// MARK: - Map Drawing View

/// Full-screen map interface where users tap to place polygon vertices
/// defining a traffic monitoring boundary.
struct MapDrawingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = MapDrawingViewModel()

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // MARK: Map Layer
                MapReader { proxy in
                    Map(position: $viewModel.cameraPosition) {
                        // Draw placed vertices as markers.
                        ForEach(Array(viewModel.vertices.enumerated()), id: \.offset) { index, coord in
                            Annotation(
                                "\(index + 1)",
                                coordinate: coord,
                                anchor: .center
                            ) {
                                ZStack {
                                    Circle()
                                        .fill(.accent)
                                        .frame(width: 28, height: 28)
                                    Text("\(index + 1)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.white)
                                }
                                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                            }
                        }

                        // Draw polygon outline if 2+ points exist.
                        if viewModel.vertices.count >= 2 {
                            let closedPath = viewModel.vertices + [viewModel.vertices[0]]
                            MapPolyline(coordinates: closedPath)
                                .stroke(.accent, lineWidth: 2.5)
                        }

                        // Draw filled polygon if 3+ points.
                        if viewModel.vertices.count >= 3 {
                            MapPolygon(coordinates: viewModel.vertices)
                                .foregroundStyle(.accent.opacity(0.15))
                                .stroke(.accent, lineWidth: 2)
                        }
                    }
                    .mapStyle(.standard(elevation: .flat))
                    .onTapGesture { screenCoord in
                        if let coordinate = proxy.convert(screenCoord, from: .local) {
                            viewModel.addVertex(at: coordinate)
                        }
                    }
                }

                // MARK: Bottom Controls
                VStack(spacing: 12) {
                    // Instruction banner
                    Text(viewModel.instructionText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())

                    // Error message
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                    }

                    // Action buttons
                    HStack(spacing: 12) {
                        Button {
                            viewModel.undoLastVertex()
                        } label: {
                            Label("Undo", systemImage: "arrow.uturn.backward")
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .disabled(viewModel.vertices.isEmpty)

                        Button {
                            viewModel.clearAllVertices()
                        } label: {
                            Label("Clear", systemImage: "trash")
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .disabled(viewModel.vertices.isEmpty)
                    }
                }
                .padding(.bottom, 16)
            }
            .navigationTitle("New Zone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        showNamePrompt()
                    }
                    .disabled(viewModel.vertices.count < 3)
                }
            }
            .alert("Name Your Zone", isPresented: $showingNameAlert) {
                TextField("Zone name", text: $viewModel.zoneName)
                Button("Cancel", role: .cancel) { }
                Button("Save") {
                    if viewModel.saveZone(to: modelContext) {
                        dismiss()
                    }
                }
                .disabled(viewModel.zoneName.trimmingCharacters(in: .whitespaces).isEmpty)
            } message: {
                Text("Enter a name for this traffic monitoring zone.")
            }
        }
    }

    // MARK: - Private

    @State private var showingNameAlert = false

    private func showNamePrompt() {
        showingNameAlert = true
    }
}

#Preview {
    MapDrawingView()
        .modelContainer(for: TrafficZone.self, inMemory: true)
}
