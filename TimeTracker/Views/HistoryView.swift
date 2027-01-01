import SwiftUI
import Charts

struct HistoryView: View {
    @EnvironmentObject var viewModel: AppViewModel
    @State private var timeRange: TimeRange = .day
    
    enum TimeRange: String, CaseIterable, Identifiable {
        case day = "Day"
        case week = "Week"
        case month = "Month"
        var id: String { self.rawValue }
    }
    
    var filteredTasks: [TaskItem] {
        let calendar = Calendar.current
        let now = Date()
        
        return viewModel.tasks.filter { task in
            let date = task.createdAt
            switch timeRange {
            case .day:
                return calendar.isDateInToday(date)
            case .week:
                return calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear)
            case .month:
                return calendar.isDate(date, equalTo: now, toGranularity: .month)
            }
        }
    }
    
    var body: some View {
        VStack {
            // Time Range Filter
            Picker("Time Range", selection: $timeRange) {
                ForEach(TimeRange.allCases) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .padding()
            .onChange(of: timeRange) { _ in
                // Show Ad on switching time range
                 if viewModel.isTrackingAuthorized {
                     InterstitialAdManager.shared.showAd()
                 }
            }
            
            // Charts Section
            if #available(iOS 16.0, *) {
                Chart {
                    ForEach(filteredTasks) { task in
                        BarMark(
                            x: .value("Category", task.category),
                            y: .value("Duration", task.totalDuration / 3600) // Hours
                        )
                        .foregroundStyle(by: .value("Category", task.category))
                    }
                }
                .frame(height: 200)
                .padding()
                .overlay(Group {
                    if filteredTasks.isEmpty {
                        Text("No data for this period")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                })
            } else {
                // Fallback for older iOS
                Text("Charts available on iOS 16+")
            }
            
            // Detailed Logs List
            List {
                Section(header: Text("Time Logs")) {
                    ForEach(filteredTasks) { task in
                        HStack {
                            Circle()
                                .fill(Color.blue) // Simplified color
                                .frame(width: 10, height: 10)
                            VStack(alignment: .leading) {
                                Text(task.title).font(.headline)
                                Text(task.category).font(.caption).foregroundColor(.gray)
                            }
                            Spacer()
                            Text(formatTime(task.totalDuration))
                                .monospacedDigit()
                        }
                    }
                }
            }
            
            if viewModel.isTrackingAuthorized {
                 AdBannerView()
                    .frame(height: 50)
            }
        }
        .navigationTitle("History & Reports")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    // Export action
                }) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
    }
    
    func formatTime(_ interval: TimeInterval) -> String {
        let hours = Int(interval) / 3600
        let minutes = Int(interval) / 60 % 60
        return String(format: "%dh %dm", hours, minutes)
    }
}
