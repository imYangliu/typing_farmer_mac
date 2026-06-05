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
                            .black.opacity(0.06),
                            .clear,
                            .black.opacity(0.14)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .ignoresSafeArea()

            VStack(spacing: 10) {
                GameHUDView(model: model)

                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 10) {
                        KeyboardFarmView(model: model)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        CropDockView(model: model)
                            .frame(height: 72)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    SidePanelView(model: model)
                        .frame(width: 232)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 14)
            .padding(.top, 28)
            .padding(.bottom, 12)
        }
        .frame(minWidth: 900, minHeight: 600)
    }
}

private struct GameHUDView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("指尖农场")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text("键盘播种，成熟收获")
                    .font(.caption.weight(.heavy))
                    .opacity(0.86)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 3, y: 2)
            .frame(minWidth: 150, alignment: .leading)

            Spacer(minLength: 6)

            HUDStatPill(title: "今日输入", value: "\(model.todayStats.totalInput)")
            HUDStatPill(title: "专注", value: "\(model.todayStats.focusSessions)")
            PermissionPill(status: model.permissionStatus)
            CoinPill(value: model.state.coins)

            GameIconButton(title: model.state.windowSettings.isAlwaysOnTop ? "取消置顶" : "窗口置顶", systemName: model.state.windowSettings.isAlwaysOnTop ? "pin.fill" : "pin") {
                model.setAlwaysOnTop(!model.state.windowSettings.isAlwaysOnTop)
            }

            GameIconButton(title: "隐藏窗口", systemName: "xmark") {
                NotificationCenter.default.post(name: .typingFarmerHideWindow, object: nil)
            }
        }
        .padding(.leading, 22)
        .padding(.trailing, 14)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(Color(red: 0.13, green: 0.19, blue: 0.08).opacity(0.58))
                .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
        )
        .overlay(Capsule().stroke(.white.opacity(0.24), lineWidth: 1))
    }
}

private struct HUDStatPill: View {
    var title: String
    var value: String

    var body: some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.system(size: 17, weight: .heavy, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(title)
                .font(.caption2.weight(.bold))
                .opacity(0.78)
        }
        .foregroundStyle(.white)
        .frame(width: 78)
        .padding(.vertical, 6)
        .background(HUDMaterialShape())
    }
}

private struct PermissionPill: View {
    var status: InputMonitor.PermissionStatus

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(status == .authorized ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(status.title)
                .font(.caption.weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .foregroundStyle(.white)
        .frame(width: 92)
        .padding(.vertical, 10)
        .background(HUDMaterialShape())
    }
}

private struct CoinPill: View {
    var value: Int

    var body: some View {
        HStack(spacing: 7) {
            ArtImage(name: "coin", contentMode: .fit)
                .frame(width: 28, height: 28)
            Text("\(value)")
                .font(.system(size: 21, weight: .heavy, design: .rounded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .foregroundStyle(.white)
        .padding(.leading, 9)
        .padding(.trailing, 14)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color(red: 0.50, green: 0.29, blue: 0.07).opacity(0.88))
                .shadow(color: .black.opacity(0.26), radius: 7, y: 3)
        )
        .overlay(Capsule().stroke(.white.opacity(0.30), lineWidth: 1))
    }
}

private struct GameIconButton: View {
    var title: String
    var systemName: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .black))
                .frame(width: 30, height: 30)
                .foregroundStyle(.white)
                .background(Circle().fill(Color.black.opacity(0.34)))
                .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .help(title)
    }
}

private struct KeyboardFarmView: View {
    @ObservedObject var model: AppViewModel

    private let rowSpacing: CGFloat = 8
    private let keySpacing: CGFloat = 5

    var body: some View {
        GeometryReader { geometry in
            let contentWidth = max(1, geometry.size.width - 20)
            let rowCandidates = KeyboardLayout.rows.enumerated().map { index, row in
                let rowUnits = CGFloat(row.reduce(0.0) { $0 + $1.widthUnits }) + rowIndentUnits(for: index)
                let rowSpacingWidth = CGFloat(row.count - 1) * keySpacing
                return (contentWidth - rowSpacingWidth) / rowUnits
            }
            let unitWidth = max(28, rowCandidates.min() ?? 34)
            let keyHeight = max(56, min(82, (geometry.size.height - rowSpacing * 4 - 24) / 5))

            ZStack {
                FarmSpriteLayer(
                    matureCount: maturePlotCount,
                    recentHitCount: recentHitPlotCount
                )
                .allowsHitTesting(false)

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
                        .padding(.leading, rowIndent(for: index, unitWidth: unitWidth))
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.11, green: 0.20, blue: 0.07).opacity(0.18))
                    .shadow(color: .black.opacity(0.16), radius: 12, y: 6)
            )
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.16), lineWidth: 1))
        }
        .frame(minHeight: 350)
    }

    private func rowIndent(for index: Int, unitWidth: CGFloat) -> CGFloat {
        unitWidth * rowIndentUnits(for: index)
    }

    private func rowIndentUnits(for index: Int) -> CGFloat {
        switch index {
        case 1:
            return 0.24
        case 2:
            return 0.42
        case 3:
            return 0.78
        default:
            return 0
        }
    }

    private var maturePlotCount: Int {
        let definitions = model.cropsByID
        return model.state.keyPlots.filter { $0.isMature(using: definitions) }.count
    }

    private var recentHitPlotCount: Int {
        let now = Date()
        return model.state.keyPlots.filter { plot in
            guard let lastHitAt = plot.lastHitAt else {
                return false
            }
            return now.timeIntervalSince(lastHitAt) < 0.65
        }.count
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
            GeometryReader { geometry in
                ZStack {
                    tileBase

                    ArtImage(name: "key_soil", contentMode: .fill)
                        .opacity(0.16)
                        .saturation(0.62)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    cropImage(in: geometry.size)

                    VStack {
                        HStack {
                            Text(plot?.keyLabel ?? "?")
                                .font(.caption2.weight(.black))
                                .foregroundStyle(.white.opacity(0.95))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.black.opacity(0.34)))
                                .lineLimit(1)
                                .minimumScaleFactor(0.55)
                            Spacer(minLength: 0)
                        }

                        Spacer(minLength: 0)

                        if isMature {
                            HStack {
                                Spacer(minLength: 0)
                                HarvestValueBadge(value: crop?.sellPrice ?? 0)
                            }
                        }

                        ProgressBar(progress: progress, isMature: isMature)
                    }
                    .padding(5)

                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(tileStrokeColor, lineWidth: tileStrokeWidth)
                        .shadow(color: tileGlowColor, radius: isMature || wasRecentlyHit ? 8 : 0)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .buttonStyle(.plain)
        .help(isMature ? "点击收获" : "点击改种当前作物")
    }

    private var tileBase: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.32, green: 0.22, blue: 0.10).opacity(0.48),
                        Color(red: 0.18, green: 0.12, blue: 0.05).opacity(0.40)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.34, green: 0.56, blue: 0.20).opacity(0.18))
                    .blur(radius: 1)
            )
            .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
    }

    private func cropImage(in size: CGSize) -> some View {
        let cropWidth = min(max(36, size.width * cropWidthRatio), max(44, size.height * 1.18))
        return ArtImage(name: cropAssetName, contentMode: .fit)
            .frame(width: cropWidth, height: max(46, size.height * cropHeightRatio))
            .opacity(cropOpacity)
            .scaleEffect(isMature ? 1.08 : 0.82 + progress * 0.24)
            .offset(y: isMature ? -4 : 4 - progress * 7)
            .shadow(color: isMature ? .yellow.opacity(0.55) : .black.opacity(0.20), radius: isMature ? 8 : 3, y: 2)
            .animation(.spring(response: 0.24, dampingFraction: 0.70), value: progress)
            .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: isMature)
    }

    private var cropWidthRatio: CGFloat {
        isMature ? 1.15 : 1.05
    }

    private var cropHeightRatio: CGFloat {
        isMature ? 1.16 : 1.04
    }

    private var cropOpacity: Double {
        isMature ? 1 : 0.72 + progress * 0.24
    }

    private var tileStrokeColor: Color {
        if isMature {
            return Color(red: 1.0, green: 0.78, blue: 0.18)
        }
        if wasRecentlyHit {
            return Color(red: 0.70, green: 1.0, blue: 0.42)
        }
        return Color(red: 0.96, green: 0.78, blue: 0.38).opacity(0.28)
    }

    private var tileStrokeWidth: CGFloat {
        isMature ? 3 : wasRecentlyHit ? 2.5 : 1
    }

    private var tileGlowColor: Color {
        if isMature {
            return .yellow.opacity(0.68)
        }
        if wasRecentlyHit {
            return Color(red: 0.62, green: 1.0, blue: 0.36).opacity(0.60)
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

private struct HarvestValueBadge: View {
    var value: Int

    var body: some View {
        HStack(spacing: 3) {
            ArtImage(name: "coin", contentMode: .fit)
                .frame(width: 12, height: 12)
            Text("+\(value)")
                .font(.caption2.weight(.heavy).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Capsule().fill(Color(red: 0.53, green: 0.30, blue: 0.05).opacity(0.88)))
        .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
    }
}

private struct ProgressBar: View {
    var progress: Double
    var isMature: Bool

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.black.opacity(0.24))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: isMature
                                ? [Color(red: 1.0, green: 0.84, blue: 0.20), Color(red: 0.96, green: 0.54, blue: 0.08)]
                                : [Color(red: 0.48, green: 0.94, blue: 0.32), Color(red: 0.19, green: 0.64, blue: 0.21)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(4, geometry.size.width * progress))
            }
        }
        .frame(height: 4)
    }
}

private struct CropDockView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        HStack(spacing: 7) {
            VStack(alignment: .leading, spacing: 2) {
                Text("种子袋")
                    .font(.headline.weight(.heavy))
                if let selected = model.selectedCrop {
                    Text("已装备 \(selected.displayName)")
                        .font(.caption2.weight(.heavy))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
            .frame(width: 76, alignment: .leading)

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
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(red: 0.13, green: 0.09, blue: 0.03).opacity(0.58))
                .shadow(color: .black.opacity(0.18), radius: 9, y: 4)
        )
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.20), lineWidth: 1))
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
            HStack(spacing: 7) {
                ArtImage(name: "\(crop.id)_stage_4", contentMode: .fit)
                    .frame(width: 44, height: 44)
                    .opacity(isUnlocked ? 1 : 0.42)

                VStack(alignment: .leading, spacing: 2) {
                    Text(crop.displayName)
                        .font(.caption.weight(.heavy))
                        .lineLimit(1)
                    Text(detailText)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }

                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected ? Color(red: 0.22, green: 0.12, blue: 0.03) : .white)
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(width: 118, height: 54)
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

    private var detailText: String {
        if isUnlocked {
            return "卖 \(crop.sellPrice) 需 \(crop.growRequirement)"
        }
        return coinCount >= crop.unlockPrice ? "可买 \(crop.unlockPrice)" : "锁定 \(crop.unlockPrice)"
    }

    private var buttonBackground: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(backgroundFill)
    }

    private var backgroundFill: LinearGradient {
        if isSelected {
            return LinearGradient(
                colors: [Color(red: 1.0, green: 0.80, blue: 0.25), Color(red: 0.88, green: 0.60, blue: 0.13)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [
                Color.white.opacity(isUnlocked ? 0.18 : 0.08),
                Color.black.opacity(isUnlocked ? 0.03 : 0.12)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private struct SidePanelView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 8) {
                StatsPanel(stats: model.todayStats)
                ShopPanel(model: model)
                FocusPanel(model: model)
                SettingsPanel(model: model)
            }
            .padding(11)
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.93, blue: 0.70).opacity(0.78),
                            Color(red: 0.87, green: 0.74, blue: 0.44).opacity(0.72)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
        )
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.52, green: 0.34, blue: 0.12).opacity(0.22), lineWidth: 1))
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
        .background(Color(red: 1.0, green: 0.82, blue: 0.38).opacity(0.30))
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
                .frame(width: 42, height: 42)
                .opacity(isUnlocked || canUnlock ? 1 : 0.45)

            VStack(alignment: .leading, spacing: 1) {
                Text(crop.displayName)
                    .font(.subheadline.weight(.heavy))
                    .lineLimit(1)
                Text(isUnlocked ? "成熟 +\(crop.sellPrice)" : "解锁 +\(crop.sellPrice)")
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
        .background(Color.white.opacity(isSelected ? 0.46 : 0.28))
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
                    .background(Color.white.opacity(0.34))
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
                    Button("隐藏") {
                        NotificationCenter.default.post(name: .typingFarmerHideWindow, object: nil)
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))

                    Button("退出") {
                        model.quit()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))
                }

                Button("重置农场", role: .destructive) {
                    model.resetFarm()
                }
                .buttonStyle(GameSmallButtonStyle(isProminent: false))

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
                .foregroundStyle(Color(red: 0.30, green: 0.17, blue: 0.05))
            content
        }
        .padding(10)
        .background(Color.white.opacity(0.24))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.54, green: 0.35, blue: 0.12).opacity(0.16), lineWidth: 1))
    }
}

private struct HUDMaterialShape: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Color(red: 0.12, green: 0.22, blue: 0.08).opacity(0.58))
            .shadow(color: .black.opacity(0.16), radius: 7, y: 3)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.22), lineWidth: 1))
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
                    .fill(isProminent ? Color(red: 0.31, green: 0.62, blue: 0.22) : Color.white.opacity(0.46))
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
        let url = Bundle.module.url(forResource: name, withExtension: "png")
            ?? Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Art")
        guard let url else {
            return nil
        }
        return NSImage(contentsOf: url)
    }
}

extension Notification.Name {
    static let typingFarmerHideWindow = Notification.Name("typingFarmerHideWindow")
}
