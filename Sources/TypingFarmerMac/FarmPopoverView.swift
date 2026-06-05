import AppKit
import SwiftUI
import TypingFarmerCore

struct FarmGameWindowView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        ZStack {
            ArtImage(name: "farm_background", contentMode: .fill)
                .overlay(
                    LinearGradient(
                        colors: [
                            .black.opacity(0.12),
                            .clear,
                            .black.opacity(0.18)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea()

            VStack(spacing: 12) {
                GameHUDView(model: model)

                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 12) {
                        KeyboardFarmView(model: model)
                        CropDockView(model: model)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    SidePanelView(model: model)
                        .frame(width: 264)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(16)
        }
        .frame(minWidth: 980, minHeight: 620)
    }
}

private struct GameHUDView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("指尖农场")
                    .font(.system(size: 25, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 2, y: 1)

                Text("敲键播种，成熟收获")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.88))
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
            }

            Spacer()

            HUDChip(title: "今日输入", value: "\(model.todayStats.totalInput)")
            HUDChip(title: "专注", value: "\(model.todayStats.focusSessions)")
            PermissionChip(status: model.permissionStatus)

            HStack(spacing: 8) {
                ArtImage(name: "coin", contentMode: .fit)
                    .frame(width: 30, height: 30)
                Text("\(model.state.coins)")
                    .font(.system(size: 21, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(Color(red: 0.46, green: 0.25, blue: 0.05).opacity(0.82))
                    .shadow(color: .black.opacity(0.24), radius: 8, y: 3)
            )
            .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }
}

private struct HUDChip: View {
    var title: String
    var value: String

    var body: some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 16, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.78))
        }
        .frame(width: 76)
        .padding(.vertical, 7)
        .background(HUDMaterialShape())
    }
}

private struct PermissionChip: View {
    var status: InputMonitor.PermissionStatus

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(status == .authorized ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(status.title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(width: 86)
        .padding(.vertical, 10)
        .background(HUDMaterialShape())
    }
}

private struct KeyboardFarmView: View {
    @ObservedObject var model: AppViewModel

    private let rowSpacing: CGFloat = 10
    private let keySpacing: CGFloat = 6

    var body: some View {
        GeometryReader { geometry in
            let maxUnits = KeyboardLayout.rows.map { $0.reduce(0) { $0 + $1.widthUnits } }.max() ?? 15
            let widestRowCount = KeyboardLayout.rows.map(\.count).max() ?? 15
            let unitWidth = max(34, (geometry.size.width - CGFloat(widestRowCount - 1) * keySpacing) / maxUnits)
            let keyHeight = max(58, min(84, (geometry.size.height - rowSpacing * 4) / 5))

            ZStack {
                FieldRows(rowCount: KeyboardLayout.rows.count)

                VStack(spacing: rowSpacing) {
                    ForEach(Array(KeyboardLayout.rows.enumerated()), id: \.offset) { index, row in
                        HStack(spacing: keySpacing) {
                            ForEach(row) { key in
                                let plot = model.state.keyPlots.first { $0.keyCode == key.keyCode }
                                KeyFarmTile(
                                    plot: plot,
                                    crop: plot.flatMap { model.cropsByID[$0.cropID] },
                                    selectedCropID: model.state.selectedCropID,
                                    onHarvest: {
                                        if let plot {
                                            model.harvest(keyID: plot.keyID)
                                        }
                                    },
                                    onPlant: {
                                        if let plot {
                                            model.plant(cropID: model.state.selectedCropID, in: plot.keyID)
                                        }
                                    }
                                )
                                .frame(width: unitWidth * key.widthUnits, height: keyHeight)
                            }
                        }
                        .padding(.leading, index == 1 ? unitWidth * 0.24 : index == 2 ? unitWidth * 0.42 : index == 3 ? unitWidth * 0.78 : 0)
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.30, green: 0.47, blue: 0.19).opacity(0.72),
                                Color(red: 0.16, green: 0.31, blue: 0.15).opacity(0.88)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.white.opacity(0.24), lineWidth: 1)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(.black.opacity(0.18), lineWidth: 4)
                            .blur(radius: 4)
                            .mask(RoundedRectangle(cornerRadius: 8))
                    )
            )
        }
        .frame(minHeight: 410)
    }
}

private struct FieldRows: View {
    var rowCount: Int

    var body: some View {
        VStack(spacing: 10) {
            ForEach(0..<rowCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.48, green: 0.66, blue: 0.30).opacity(index.isMultiple(of: 2) ? 0.18 : 0.10),
                                Color(red: 0.13, green: 0.25, blue: 0.11).opacity(0.20)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.white.opacity(0.06), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 9)
    }
}

private struct KeyFarmTile: View {
    var plot: KeyPlotState?
    var crop: CropDefinition?
    var selectedCropID: String
    var onHarvest: () -> Void
    var onPlant: () -> Void

    private var progress: Double {
        guard let plot, let crop else {
            return 0
        }
        return min(1, Double(plot.progress) / Double(crop.growRequirement))
    }

    private var isMature: Bool {
        guard let plot, let crop else {
            return false
        }
        return plot.progress >= crop.growRequirement
    }

    private var wasRecentlyHit: Bool {
        guard let lastHitAt = plot?.lastHitAt else {
            return false
        }
        return Date().timeIntervalSince(lastHitAt) < 0.65
    }

    var body: some View {
        Button {
            if isMature {
                onHarvest()
            } else {
                onPlant()
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.51, green: 0.68, blue: 0.31),
                                Color(red: 0.32, green: 0.53, blue: 0.23)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .black.opacity(0.24), radius: 4, y: 2)

                ArtImage(name: "key_soil", contentMode: .fill)
                    .opacity(0.34)
                    .saturation(0.85)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.16),
                                .clear,
                                .black.opacity(0.18)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                VStack(spacing: 2) {
                    HStack {
                        Text(plot?.keyLabel ?? "?")
                            .font(.caption.weight(.black))
                            .foregroundStyle(.white.opacity(0.94))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.black.opacity(0.28))
                            .clipShape(Capsule())
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                        Spacer(minLength: 0)
                    }

                    Spacer(minLength: 0)

                    ZStack(alignment: .bottom) {
                        Capsule()
                            .fill(Color.black.opacity(0.08))
                            .frame(height: 7)
                            .padding(.horizontal, 8)
                            .blur(radius: 1)

                        ArtImage(name: cropAssetName, contentMode: .fit)
                            .frame(maxWidth: .infinity)
                            .frame(height: cropHeight)
                            .opacity(cropOpacity)
                            .scaleEffect(isMature ? 1.14 : 0.72 + progress * 0.34)
                            .offset(y: isMature ? -3 : 2 - progress * 4)
                            .shadow(color: isMature ? .yellow.opacity(0.55) : .black.opacity(0.18), radius: isMature ? 7 : 3, y: 2)
                            .animation(.spring(response: 0.24, dampingFraction: 0.70), value: progress)
                            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: isMature)
                    }

                    ProgressBar(progress: progress, isMature: isMature)
                }
                .padding(6)

                if isMature {
                    MatureHarvestBadge(value: crop?.sellPrice ?? 0)
                        .padding(5)
                }

                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(tileStrokeColor, lineWidth: tileStrokeWidth)
                    .shadow(color: tileGlowColor, radius: wasRecentlyHit || isMature ? 8 : 0)
            }
        }
        .buttonStyle(.plain)
        .help(isMature ? "点击收获" : "点击改种当前作物")
    }

    private var cropHeight: CGFloat {
        isMature ? 50 : 30 + CGFloat(progress) * 15
    }

    private var cropOpacity: Double {
        isMature ? 1 : 0.52 + progress * 0.42
    }

    private var tileStrokeColor: Color {
        if isMature {
            return Color(red: 1.0, green: 0.82, blue: 0.24)
        }
        if wasRecentlyHit {
            return Color(red: 0.72, green: 1.0, blue: 0.46)
        }
        return .white.opacity(0.22)
    }

    private var tileStrokeWidth: CGFloat {
        isMature ? 3 : wasRecentlyHit ? 2.5 : 1
    }

    private var tileGlowColor: Color {
        if isMature {
            return .yellow.opacity(0.72)
        }
        if wasRecentlyHit {
            return Color(red: 0.60, green: 1.0, blue: 0.36).opacity(0.70)
        }
        return .clear
    }

    private var cropAssetName: String {
        guard let crop else {
            return "\(selectedCropID)_stage_1"
        }
        let stage = max(1, min(crop.stageCount, Int(ceil(progress * Double(crop.stageCount)))))
        return "\(crop.id)_stage_\(stage)"
    }
}

private struct MatureHarvestBadge: View {
    var value: Int

    var body: some View {
        VStack {
            HStack {
                Spacer()
                ArtImage(name: "harvest_badge", contentMode: .fit)
                    .frame(width: 23, height: 23)
                    .shadow(color: .yellow.opacity(0.75), radius: 6)
            }
            Spacer()
            HStack(spacing: 3) {
                ArtImage(name: "coin", contentMode: .fit)
                    .frame(width: 14, height: 14)
                Text("+\(value)")
                    .font(.caption2.weight(.heavy).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(Color(red: 0.52, green: 0.30, blue: 0.05).opacity(0.94))
                    .shadow(color: .black.opacity(0.28), radius: 4, y: 2)
            )
        }
    }
}

private struct ProgressBar: View {
    var progress: Double
    var isMature: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.black.opacity(0.2))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: isMature
                                ? [Color(red: 1.0, green: 0.86, blue: 0.25), Color(red: 0.98, green: 0.58, blue: 0.10)]
                                : [Color(red: 0.46, green: 0.95, blue: 0.34), Color(red: 0.19, green: 0.66, blue: 0.22)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(4, geometry.size.width * progress))
            }
        }
        .frame(height: 5)
    }
}

private struct CropDockView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("种子袋")
                    .font(.headline.weight(.heavy))
                if let selected = model.selectedCrop {
                    Text("已装备 \(selected.displayName)")
                        .font(.caption.weight(.heavy))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(red: 0.98, green: 0.78, blue: 0.24)))
                        .foregroundStyle(Color(red: 0.22, green: 0.12, blue: 0.03))
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.42), radius: 2, y: 1)

            HStack(spacing: 9) {
                ForEach(model.crops) { crop in
                    CropDockButton(
                        crop: crop,
                        isSelected: model.state.selectedCropID == crop.id,
                        isUnlocked: model.state.unlockedCropIDs.contains(crop.id),
                        coinCount: model.state.coins,
                        onSelect: { model.selectCrop(id: crop.id) },
                        onUnlock: { model.unlockCrop(id: crop.id) }
                    )
                }

                Spacer(minLength: 0)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.25, green: 0.17, blue: 0.07).opacity(0.82),
                            Color(red: 0.14, green: 0.11, blue: 0.04).opacity(0.86)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
        )
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.22), lineWidth: 1))
    }
}

private struct CropDockButton: View {
    var crop: CropDefinition
    var isSelected: Bool
    var isUnlocked: Bool
    var coinCount: Int
    var onSelect: () -> Void
    var onUnlock: () -> Void

    var body: some View {
        Button {
            if isUnlocked {
                onSelect()
            } else {
                onUnlock()
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 7) {
                    ArtImage(name: "\(crop.id)_stage_4", contentMode: .fit)
                        .frame(width: 34, height: 34)
                        .opacity(isUnlocked ? 1 : 0.42)

                    Spacer(minLength: 0)

                    Text(statusText)
                        .font(.caption2.weight(.black))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(statusFill))
                }

                Text(crop.displayName)
                    .font(.caption.weight(.heavy))
                    .lineLimit(1)

                HStack(spacing: 4) {
                    if isUnlocked {
                        Text("卖 \(crop.sellPrice)")
                        Text("需 \(crop.growRequirement)")
                    } else {
                        ArtImage(name: "coin", contentMode: .fit)
                            .frame(width: 12, height: 12)
                        Text("\(crop.unlockPrice)")
                    }
                }
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.70)
            }
            .foregroundStyle(isSelected ? Color(red: 0.22, green: 0.12, blue: 0.03) : .white)
            .padding(8)
            .frame(width: 112, height: 88)
            .background(buttonBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? .white.opacity(0.86) : .white.opacity(0.18), lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: isSelected ? .yellow.opacity(0.30) : .clear, radius: 8, y: 2)
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked && coinCount < crop.unlockPrice)
        .opacity(!isUnlocked && coinCount < crop.unlockPrice ? 0.58 : 1)
        .help(isUnlocked ? "选择\(crop.displayName)" : "解锁\(crop.displayName)")
    }

    private var buttonBackground: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(backgroundFill)
    }

    private var backgroundFill: LinearGradient {
        if isSelected {
            return LinearGradient(
                colors: [Color(red: 1.0, green: 0.80, blue: 0.26), Color(red: 0.86, green: 0.60, blue: 0.16)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [
                Color.white.opacity(isUnlocked ? 0.24 : 0.10),
                Color.black.opacity(isUnlocked ? 0.04 : 0.12)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var statusText: String {
        if isSelected {
            return "装备"
        }
        if isUnlocked {
            return "可种"
        }
        return coinCount >= crop.unlockPrice ? "可买" : "锁定"
    }

    private var statusFill: Color {
        if isSelected {
            return .white.opacity(0.50)
        }
        if isUnlocked {
            return Color(red: 0.31, green: 0.62, blue: 0.22).opacity(0.78)
        }
        return (coinCount >= crop.unlockPrice ? Color(red: 0.84, green: 0.55, blue: 0.16) : Color.black).opacity(0.38)
    }
}

private struct SidePanelView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        VStack(spacing: 9) {
            StatsPanel(stats: model.todayStats)
            ShopPanel(model: model)
            FocusPanel(model: model)
            SettingsPanel(model: model)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.99, green: 0.93, blue: 0.72).opacity(0.94),
                            Color(red: 0.88, green: 0.77, blue: 0.48).opacity(0.94)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(0.24), radius: 12, y: 5)
        )
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.50), lineWidth: 1))
    }
}

private struct StatsPanel: View {
    var stats: DailyStats

    var body: some View {
        GamePanel(title: "今日农场") {
            VStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("\(stats.totalInput)")
                        .font(.system(size: 28, weight: .heavy, design: .rounded).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                    Text("次耕作")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }

                HStack(spacing: 6) {
                    StatBlock(title: "键盘", value: stats.keyboardCount)
                    StatBlock(title: "鼠标", value: stats.mouseCount)
                    StatBlock(title: "专注", value: stats.focusSessions)
                }
            }
        }
    }
}

private struct StatBlock: View {
    var title: String
    var value: Int

    var body: some View {
        VStack(spacing: 1) {
            Text("\(value)")
                .font(.system(size: 16, weight: .heavy, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(Color(red: 1.0, green: 0.82, blue: 0.38).opacity(0.38))
        .clipShape(RoundedRectangle(cornerRadius: 7))
    }
}

private struct ShopPanel: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GamePanel(title: "作物订单") {
            VStack(spacing: 7) {
                ForEach(displayCrops) { crop in
                    CropOrderRow(
                        crop: crop,
                        isUnlocked: model.state.unlockedCropIDs.contains(crop.id),
                        canUnlock: model.state.coins >= crop.unlockPrice,
                        isSelected: model.state.selectedCropID == crop.id,
                        onPrimaryAction: {
                            if model.state.unlockedCropIDs.contains(crop.id) {
                                model.selectCrop(id: crop.id)
                            } else {
                                model.unlockCrop(id: crop.id)
                            }
                        }
                    )
                }

                if model.lockedCrops.isEmpty {
                    Text("已解锁全部作物")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
            }
        }
    }

    private var displayCrops: [CropDefinition] {
        let nextLocked = Array(model.lockedCrops.prefix(2))
        if nextLocked.isEmpty {
            return Array(model.unlockedCrops.suffix(2))
        }
        return nextLocked
    }
}

private struct CropOrderRow: View {
    var crop: CropDefinition
    var isUnlocked: Bool
    var canUnlock: Bool
    var isSelected: Bool
    var onPrimaryAction: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            ArtImage(name: "\(crop.id)_stage_4", contentMode: .fit)
                .frame(width: 34, height: 34)
                .opacity(isUnlocked || canUnlock ? 1 : 0.45)

            VStack(alignment: .leading, spacing: 1) {
                Text(crop.displayName)
                    .font(.subheadline.weight(.heavy))
                    .lineLimit(1)
                Text(isUnlocked ? "成熟收 \(crop.sellPrice) 金币" : "解锁后成熟 +\(crop.sellPrice)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }

            Spacer(minLength: 4)

            Button {
                onPrimaryAction()
            } label: {
                HStack(spacing: 3) {
                    if isUnlocked {
                        Text(isSelected ? "已装备" : "装备")
                    } else {
                        ArtImage(name: "coin", contentMode: .fit)
                            .frame(width: 14, height: 14)
                        Text("\(crop.unlockPrice)")
                    }
                }
                .font(.caption.weight(.heavy).monospacedDigit())
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
            }
            .buttonStyle(GameSmallButtonStyle(isProminent: isUnlocked ? !isSelected : canUnlock))
            .disabled((!isUnlocked && !canUnlock) || isSelected)
        }
        .padding(7)
        .background(Color.white.opacity(isSelected ? 0.52 : 0.34))
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(isSelected ? Color(red: 0.98, green: 0.72, blue: 0.20).opacity(0.75) : .white.opacity(0.12), lineWidth: 1)
        )
    }
}

private struct FocusPanel: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GamePanel(title: "番茄钟") {
            VStack(spacing: 8) {
                Text(model.pomodoro.formattedRemainingTime)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.42))
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                Stepper("\(model.pomodoro.durationMinutes) 分钟", value: durationBinding, in: 1...180)
                    .font(.caption.weight(.semibold))

                HStack(spacing: 8) {
                    Button(model.pomodoro.isRunning ? "暂停" : "开始") {
                        if model.pomodoro.isRunning {
                            model.pausePomodoro()
                        } else {
                            model.startPomodoro()
                        }
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: true))

                    Button("重置") {
                        model.resetPomodoro()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))
                }
            }
        }
    }

    private var durationBinding: Binding<Int> {
        Binding(
            get: { model.pomodoro.durationMinutes },
            set: { model.setPomodoroDuration($0) }
        )
    }
}

private struct SettingsPanel: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GamePanel(title: "工具棚") {
            VStack(alignment: .leading, spacing: 8) {
                Toggle("窗口置顶", isOn: alwaysOnTopBinding)
                    .font(.caption.weight(.semibold))

                HStack(spacing: 8) {
                    Button("请求权限") {
                        model.requestAccessibilityPermission()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: model.permissionStatus != .authorized))

                    Button("刷新") {
                        model.refreshPermission()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))
                }

                HStack(spacing: 8) {
                    Button("重置农场", role: .destructive) {
                        model.resetFarm()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))

                    Button("退出") {
                        model.quit()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))
                }

                if let error = model.lastError {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var alwaysOnTopBinding: Binding<Bool> {
        Binding(
            get: { model.state.windowSettings.isAlwaysOnTop },
            set: { model.setAlwaysOnTop($0) }
        )
    }
}

private struct GamePanel<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline.weight(.heavy))
                .foregroundStyle(Color(red: 0.3, green: 0.17, blue: 0.05))
            content
        }
        .padding(10)
        .background(Color.white.opacity(0.30))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.54, green: 0.35, blue: 0.12).opacity(0.18), lineWidth: 1))
    }
}

private struct HUDMaterialShape: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Color(red: 0.15, green: 0.25, blue: 0.11).opacity(0.68))
            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.24), lineWidth: 1))
    }
}

private struct GameSmallButtonStyle: ButtonStyle {
    var isProminent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.heavy))
            .foregroundStyle(isProminent ? .white : Color(red: 0.28, green: 0.16, blue: 0.05))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 2)
            .padding(.vertical, 1)
            .frame(minHeight: 26)
            .background(
                RoundedRectangle(cornerRadius: 7)
                    .fill(isProminent ? Color(red: 0.31, green: 0.62, blue: 0.22) : Color.white.opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .stroke(isProminent ? .white.opacity(0.3) : Color(red: 0.54, green: 0.35, blue: 0.12).opacity(0.22), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

private struct ArtImage: View {
    enum ContentMode {
        case fit
        case fill
    }

    var name: String
    var contentMode: ContentMode

    var body: some View {
        if let image = loadImage(named: name) {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode == .fit ? .fit : .fill)
        } else {
            fallback
        }
    }

    private var fallback: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.58, green: 0.75, blue: 0.35), Color(red: 0.33, green: 0.53, blue: 0.25)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }

    private func loadImage(named name: String) -> NSImage? {
        guard let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Art") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }
}
