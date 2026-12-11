import SwiftData
import SwiftUI

enum CircuitRoute: Hashable {
    case detail(UUID)
    case workout(UUID)
}

struct CircuitsListView: View {
    var onWorkoutSaved: () -> Void = {}

    @Query(sort: [SortDescriptor(\Circuit.name)]) private var circuits: [Circuit]
    @Query(sort: [SortDescriptor(\WorkoutLog.performedAt, order: .reverse)]) private var logs: [WorkoutLog]
    @State private var path = NavigationPath()
    @State private var creating = false

    private var featured: Circuit? {
        let recentIDs = logs.compactMap { $0.circuit?.uuid }
        guard let id = FeaturedCircuit.id(recentIDs: recentIDs, availableIDs: circuits.map(\.uuid)) else {
            return nil
        }
        return circuits.first { $0.uuid == id }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if circuits.isEmpty {
                    ContentUnavailableView(
                        "No circuits",
                        systemImage: "list.bullet",
                        description: Text("Circuits you build will show up here. The sample is added the first time the app opens.")
                    )
                } else {
                    List {
                        if let featured {
                            TodayHeroCard(circuit: featured) {
                                path.append(CircuitRoute.workout(featured.uuid))
                            }
                            .oneBellAppear(index: 0)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 6, trailing: 16))
                            .buttonStyle(.plain)
                        }
                        ForEach(Array(circuits.enumerated()), id: \.element.uuid) { index, circuit in
                            NavigationLink(value: CircuitRoute.detail(circuit.uuid)) {
                                CircuitRow(circuit: circuit, featured: circuit.uuid == featured?.uuid)
                                    .oneBellAppear(index: index + 1)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                        }
                    }
                    .oneBellList()
                    .listRowSpacing(12)
                }
            }
            .oneBellScreen()
            .navigationTitle("Circuits")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        creating = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New circuit")
                }
            }
            .navigationDestination(for: CircuitRoute.self) { route in
                switch route {
                case .detail(let id):
                    if let circuit = circuits.first(where: { $0.uuid == id }) {
                        CircuitDetailView(circuit: circuit) { saved in
                            path = NavigationPath()
                            if saved {
                                onWorkoutSaved()
                            }
                        } onDuplicated: { copyID in
                            path.append(CircuitRoute.detail(copyID))
                        } onDeleted: {
                            path = NavigationPath()
                        }
                    }
                case .workout(let id):
                    if let circuit = circuits.first(where: { $0.uuid == id }) {
                        WorkoutPlayerView(circuit: circuit) { saved in
                            path = NavigationPath()
                            if saved {
                                onWorkoutSaved()
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $creating) {
                NavigationStack {
                    CircuitEditorView(draft: CircuitDraft.newCircuit()) { id in
                        creating = false
                        path.append(CircuitRoute.detail(id))
                    }
                }
            }
        }
    }
}

private struct TodayHeroCard: View {
    let circuit: Circuit
    var start: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            OneBellOverline(text: "Today", color: .oneBellWhite)
            Text(circuit.name)
                .font(OneBellFont.hero)
                .tracking(OneBellFont.heroTracking)
                .foregroundStyle(Color.oneBellWhite)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: start) {
                Text("Start")
            }
            .buttonStyle(OneBellHeroButtonStyle())
            .disabled(circuit.orderedSteps.isEmpty)
            .accessibilityLabel("Start \(circuit.name)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(OneBellMetrics.heroPadding)
        .background(alignment: .topTrailing) {
            Circle()
                .fill(Color.oneBellWhite.opacity(0.10))
                .frame(width: 220, height: 220)
                .offset(x: 70, y: -80)
        }
        .background(
            LinearGradient(
                colors: [Color.oneBellPrimary, Color.oneBellPrimaryPressed],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.heroRadius, style: .continuous))
    }
}

private struct CircuitRow: View {
    let circuit: Circuit
    var featured = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            OneBellIconTile(systemName: "dumbbell.fill")
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(circuit.name)
                        .font(OneBellFont.cardTitle)
                        .foregroundStyle(Color.oneBellNavy)
                    if circuit.isSeeded {
                        OneBellPill(text: "Sample")
                    }
                }
                HStack(spacing: 6) {
                    OneBellPill(text: DurationFormat.roundsAccessibility(circuit.rounds))
                    OneBellPill(text: exerciseCount)
                }
                Text("\(DurationFormat.countdown(TimeInterval(circuit.restBetweenRounds))) rest")
                    .font(.subheadline)
                    .foregroundStyle(Color.oneBellSlate)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .oneBellCard()
        .oneBellFeaturedStrip(featured)
    }

    private var exerciseCount: String {
        let count = circuit.orderedSteps.count
        return count == 1 ? "1 exercise" : "\(count) exercises"
    }
}
