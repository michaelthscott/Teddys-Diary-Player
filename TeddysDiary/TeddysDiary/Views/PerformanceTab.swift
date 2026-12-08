//
//  PerformanceTab.swift
//  TeddysDiary
//
//  Created by Michael Scott on 06/12/2026.
//

import SwiftUI

/// The diary as it's performed: its title, the week and day being read, and the week's text, with
/// the part being spoken highlighted.
struct PerformanceTab: View {
    @Environment(Performance.self) var performance

    /// The week to show: the one being read, or the one the performance starts from.
    private var weekIndex: Int {
        performance.progress.currentPart?.weekIndex ?? performance.announcedWeekIndex ?? 0
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            WeekView(week: performance.diary.weeks[weekIndex], weekIndex: weekIndex, parts: parts(ofWeek: weekIndex))
            Divider()
            controls
                .padding()
        }
    }

    /// The parts of the week, by day.
    private func parts(ofWeek weekIndex: Int) -> [DiaryPart] {
        performance.parts.filter { $0.weekIndex == weekIndex }
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("Teddy’s Diary")
                .font(.largeTitle)
                .opacity(performance.progress.isTitleAnnounced || performance.state == .stopped ? 1 : 0)
            if let part = performance.progress.currentPart {
                let day = performance.diary.weeks[part.weekIndex].days[part.dayIndex]
                Text("Week \(part.weekIndex + 1) · \(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted, timeZone: .gmt)))")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .animation(.default, value: performance.progress.isTitleAnnounced)
    }

    private var controls: some View {
        HStack(spacing: 24) {
            switch performance.state {
            case .playing:
                Button("Pause", systemImage: "pause.fill", action: performance.pause)
            case .paused, .stopped:
                Button("Play", systemImage: "play.fill", action: performance.play)
            }
            Button("Stop", systemImage: "stop.fill", action: performance.stop)
                .disabled(performance.state == .stopped)
        }
        .labelStyle(.iconOnly)
        .font(.title)
        .buttonStyle(.borderless)
    }
}

/// A week of the diary, scrolling to keep the part being spoken in view.
private struct WeekView: View {
    @Environment(Performance.self) var performance
    let week: Week
    let weekIndex: Int
    let parts: [DiaryPart]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    ForEach(Array(week.days.enumerated()), id: \.element.id) { dayIndex, day in
                        DayView(parts: parts.filter { $0.dayIndex == dayIndex })
                    }
                }
                .padding()
                .frame(maxWidth: 700, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: performance.progress.currentPart) { _, part in
                guard let part else { return }
                withAnimation {
                    proxy.scrollTo(part.id, anchor: .center)
                }
            }
        }
    }
}

/// A day: on the week's first day, the week's months, then its date as a heading, and Teddy's entry.
private struct DayView: View {
    @Environment(Performance.self) var performance
    let parts: [DiaryPart]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(passages, id: \.first?.id) { passage in
                passageView(passage)
            }
        }
    }

    /// The day's parts, grouped into the months, the date and the entry.
    private var passages: [[DiaryPart]] {
        var passages: [[DiaryPart]] = []
        for part in parts {
            if let last = passages.last?.last, last.kind == part.kind {
                passages[passages.count - 1].append(part)
            } else {
                passages.append([part])
            }
        }
        return passages
    }

    @ViewBuilder
    private func passageView(_ passage: [DiaryPart]) -> some View {
        let kind = passage.first?.kind ?? .entry
        let text = passage.map(sentence).reduce(Text("")) { Text("\($0)\($1)") }
        switch kind {
        case .month:
            text.font(.title2).bold()
                .id(passage.first?.id)
        case .date:
            text.font(.headline)
                .id(passage.first?.id)
        case .entry:
            text.font(.body)
                .anchors(passage)
        }
    }

    /// A sentence, highlighted while it's spoken and dimmed until it has been.
    private func sentence(_ part: DiaryPart) -> Text {
        let progress = performance.progress
        let isCurrent = progress.currentPart == part
        let isRecited = progress.recitedPartIDs.contains(part.id) || performance.state == .stopped
        let text = Text(part.index > 0 ? " " + part.heading : part.heading)
        if isCurrent {
            return text.foregroundStyle(.tint).bold()
        }
        return text.foregroundStyle(isRecited ? .primary : .secondary)
    }
}

private extension View {
    /// Makes each part of the passage a place to scroll to.
    func anchors(_ passage: [DiaryPart]) -> some View {
        background {
            ZStack {
                ForEach(passage) { part in
                    Color.clear.id(part.id)
                }
            }
        }
    }
}

#Preview("PerformanceTab", traits: .modifier(PreviewPerformance())) {
    PerformanceTab()
}
