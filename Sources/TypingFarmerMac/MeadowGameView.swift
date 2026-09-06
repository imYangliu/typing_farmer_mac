import AppKit
import SwiftUI
import TypingFarmerCore
import TypingFarmerMacSupport

private let bark = Color(red: 0.29, green: 0.19, blue: 0.11)
private let parchment = Color(red: 1, green: 0.94, blue: 0.76)

/// World coordinates keep the farm, interaction regions and particle destinations
/// together at every window size. UI panels never take space away from the world.
struct MeadowGameView: View {
    @ObservedObject var model: AppViewModel
    @State private var showKeys = false
    @State private var hoveredPlot: String?
    @State private var wateringMode = true
    @State private var selectedSeedTray = false
    @State private var petHearts = false
    @State private var celebration = false
    private let worldSize = CGSize(width: 1040, height: 680)

    var body: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width / 1040, geometry.size.height / 680)
            ZStack {
                Color(red: 0.16, green: 0.28, blue: 0.17)
                world
                    .frame(width: 1040, height: 680)
                    .scaleEffect(scale)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                if model.isJournalPresented {
                    Color.black.opacity(0.38).onTapGesture { model.isJournalPresented = false }
                    FarmJournalView(model: model)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(bark, lineWidth: 5))
                        .shadow(color: .black.opacity(0.35), radius: 30, y: 12)
                        .transition(.scale(scale: 0.93).combined(with: .opacity))
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.2), value: model.isJournalPresented)
        .onChange(of: model.state.progression.level) { old, new in
            guard new > old else { return }
            celebration = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { celebration = false }
        }
    }

    private var world: some View {
        ZStack {
            ArtImage(name: "meadow_world", contentMode: .fill).frame(width: 1040, height: 680).clipped()
                .overlay(sceneTint).allowsHitTesting(false)
            MeadowAtmosphere(night: model.windowSettings.scene == "夜晚")
                .allowsHitTesting(false)
            // In-world entrances: the farmhouse is the shop; the bridge sign is the quest board.
            worldEntrance("种子小铺", icon: "basket.fill", at: CGPoint(x: 115, y: 228)) { model.openJournal("集市") }
            worldEntrance("许愿木牌", icon: "flag.fill", at: CGPoint(x: 838, y: 525)) { model.openJournal("目标") }

            field.position(x: 520, y: 367)
            decorationWorld
            FarmSpriteLayer(plots: spritePlots, pets: spritePets, harvestEvents: model.harvestAnimationEvents, coinDestination: CGPoint(x: 839, y: 48))
                .frame(width: 1040, height: 680).allowsHitTesting(false)
            titleSign.position(x: 415, y: 54)
            HStack(spacing: 10) {
                ArtImage(name: "coin", contentMode: .fit).frame(width: 28, height: 28)
                Text(model.state.coins.formatted()).font(.system(size: 24, weight: .heavy, design: .rounded)).monospacedDigit()
            }.padding(.horizontal, 18).padding(.vertical, 9).background(WoodPlaque())
                .position(x: 839, y: 48)
            HStack(spacing: 7) {
                tinyButton("键位提示", "keyboard", active: showKeys) { showKeys.toggle() }
                tinyButton("农场设置", "gearshape.fill") {
                    model.openJournal("设置")
                }
                tinyButton(model.windowSettings.isCompact ? "展开" : "迷你", "arrow.down.right.and.arrow.up.left") { model.setCompact(!model.windowSettings.isCompact) }
                tinyButton("隐藏", "xmark") { NotificationCenter.default.post(name: .typingFarmerHideWindow, object: nil) }
            }.position(x: 930, y: 99)
            if model.permissionStatus != .authorized {
                Button(model.isDemo ? "自由试玩" : "连接键盘 · 开启自动生长") {
                    if model.isDemo { model.demoGrowth() }
                    else {
                        model.openJournal("设置")
                    }
                }.buttonStyle(MeadowButtonStyle()).position(x: 370, y: 136)
            }
            objectiveNote.position(x: 663, y: 145)
            companion.position(x: 130, y: 549)
            toolbelt.position(x: 516, y: 620)
            if selectedSeedTray { seedTray.position(x: 520, y: 535).transition(.move(edge: .bottom).combined(with: .opacity)) }
            if model.isDecorating {
                HStack {
                    Text("点击田边的圆圈，安放你的小装饰")
                    Button("布置好了") { model.isDecorating = false }.buttonStyle(MeadowButtonStyle())
                }.font(.caption.bold()).padding(10).background(WoodPlaque()).position(x: 520, y: 565)
            }
            if let text = model.activityMessage {
                Text(text).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(bark)
                    .padding(.horizontal, 20).padding(.vertical, 11).background(WoodPlaque())
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
                    .position(x: 520, y: 205).allowsHitTesting(false)
            }
            if celebration {
                VStack(spacing: 4) {
                    Text("✦  农场升级  ✦").font(.system(size: 30, weight: .heavy, design: .rounded))
                    Text("你的小天地已经来到 Lv.\(model.state.progression.level)").font(.headline)
                }.foregroundStyle(bark).padding(25).background(WoodPlaque()).position(x: 520, y: 290)
                    .transition(.scale.combined(with: .opacity)).allowsHitTesting(false)
            }
        }
        .foregroundStyle(bark)
        .animation(.spring(response: 0.32, dampingFraction: 0.7), value: selectedSeedTray)
        .animation(.spring(response: 0.4, dampingFraction: 0.65), value: celebration)
    }

    private var titleSign: some View {
        HStack(spacing: 13) {
            ArtImage(name: "wheat_stage_4", contentMode: .fit).frame(width: 38, height: 43)
            VStack(alignment: .leading, spacing: 2) {
                Text("指尖农场").font(.system(size: 26, weight: .heavy, design: .serif))
                Text("一方小田 · 慢慢长大").font(.system(size: 10, weight: .medium))
            }
            Rectangle().fill(bark.opacity(0.18)).frame(width: 1, height: 31)
            VStack(spacing: 3) {
                Text("Lv.\(model.state.progression.level)").font(.system(size: 16, weight: .heavy, design: .rounded))
                Capsule().fill(bark.opacity(0.15)).frame(width: 48, height: 5)
                    .overlay(alignment: .leading) { Capsule().fill(Color(red: 0.41, green: 0.58, blue: 0.24)).frame(width: 48 * model.state.progression.levelProgress, height: 5) }
            }
        }.padding(.horizontal, 18).padding(.vertical, 9).background(WoodPlaque())
    }

    private var field: some View {
        let placements = MeadowLayout.plots
        return ZStack {
            // Crops are the main visual, soil is one low, cohesive field rather than keycaps.
            ForEach(placements) { position in
                if let plot = model.state.keyPlots.first(where: { $0.keyCode == position.key.keyCode }),
                   let crop = model.cropsByID[plot.cropID] {
                    MeadowCropTile(plot: plot, crop: model.pricedCrop(crop), showKey: showKeys,
                                   hovered: hoveredPlot == plot.keyID) {
                        if plot.isMature(using: model.cropsByID) { model.harvest(keyID: plot.keyID) }
                        else if wateringMode { model.tendPlot(keyID: plot.keyID) }
                        else if plot.progress == 0 { model.plant(cropID: model.state.selectedCropID, in: plot.keyID) }
                    }
                    .frame(width: position.rect.width, height: position.rect.height)
                    .position(x: position.rect.midX, y: position.rect.midY)
                    .onHover { hoveredPlot = $0 ? plot.keyID : (hoveredPlot == plot.keyID ? nil : hoveredPlot) }
                    .zIndex(Double(position.rect.midY))
                }
            }
            if CommandLine.arguments.contains("--snapshot") {
                HStack(spacing: 18) {
                    ArtImage(name: "pet_dog_idle", contentMode: .fit).frame(width: 44, height: 44)
                    ArtImage(name: "pet_cat_idle", contentMode: .fit).frame(width: 36, height: 36)
                }.position(x: 200, y: 285).allowsHitTesting(false).zIndex(501)
            }
            if let hoveredPlot, let plot = model.state.keyPlots.first(where: { $0.keyID == hoveredPlot }), let crop = model.cropsByID[plot.cropID] {
                Text("\(crop.displayName) · \(plot.progress)/\(crop.growRequirement)  \(plot.isMature(using: model.cropsByID) ? "点击收获" : wateringMode ? "点击浇水" : plot.progress == 0 ? "点击播种" : "生长中，收获后可改种")")
                    .font(.caption.bold()).padding(.horizontal, 12).padding(.vertical, 7).background(WoodPlaque())
                    .position(x: 380, y: 312).allowsHitTesting(false).zIndex(502)
            }
        }.frame(width: 760, height: 300)
    }

    private var spritePlots: [FarmSpritePlot] {
        MeadowLayout.plots.compactMap { position in
            guard let plot = model.state.keyPlots.first(where: { $0.keyCode == position.key.keyCode }) else { return nil }
            return FarmSpritePlot(keyID: plot.keyID, rect: position.rect.offsetBy(dx: 140, dy: 217), isMature: plot.isMature(using: model.cropsByID),
                                  wasRecentlyHit: plot.lastHitAt.map { Date().timeIntervalSince($0) < 0.65 } ?? false, soilStage: 1)
        }
    }
    private var spritePets: [FarmSpritePet] {
        model.state.adoptedPets.compactMap { pet in
            guard let definition = model.petDefinition(for: pet) else { return nil }
            return FarmSpritePet(id: pet.id, species: definition.species, assetPrefix: definition.assetPrefix)
        }
    }

    private var objectiveNote: some View {
        Button { model.openJournal("目标") } label: {
            HStack(spacing: 9) {
                Image(systemName: "sun.max.fill").foregroundStyle(Color(red: 0.74, green: 0.44, blue: 0.13)).font(.title2)
                VStack(alignment: .leading, spacing: 3) {
                    Text(model.matureCount > 0 ? "今天是丰收的好日子" : "每一次敲击，都在播种").font(.system(size: 12, weight: .bold))
                    Text(model.matureCount > 0 ? "\(model.matureCount) 块田地在等你 · 点击摘下" : "照料嫩苗，收获你的第一份惊喜")
                        .font(.system(size: 10)).opacity(0.75)
                }
            }.padding(12).background(WoodPlaque())
        }.buttonStyle(.plain)
    }

    private var companion: some View {
        Button {
            petHearts = true
            GameAudio.shared.play("pet")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { petHearts = false }
        } label: {
            VStack(spacing: 0) {
                Text(petHearts ? "♥  最喜欢和你一起种田！" : model.isDemo ? "自由试玩 · 点嫩苗浇水吧" : model.permissionStatus == .authorized ? "你忙你的，我守着小田。" : "先点嫩苗试试，随时都能玩")
                    .font(.system(size: 10, weight: .bold)).padding(8).background(WoodPlaque())
                ArtImage(name: "pet_dog_idle", contentMode: .fit).frame(width: 65, height: 65)
                    .rotationEffect(.degrees(petHearts ? -8 : 0)).scaleEffect(petHearts ? 1.12 : 1)
                Text("向导 · 阿麦").font(.system(size: 9, weight: .bold)).foregroundStyle(parchment).shadow(color: bark, radius: 2)
            }
        }.buttonStyle(.plain).help("摸摸农场伙伴")
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: petHearts)
    }

    private var toolbelt: some View {
        HStack(spacing: 9) {
            beltTool("浇水", icon: "drop.fill", active: wateringMode) { wateringMode = true; selectedSeedTray = false }
            Button { wateringMode = false; selectedSeedTray.toggle() } label: {
                VStack(spacing: 1) {
                    ArtImage(name: "\(model.state.selectedCropID)_stage_4", contentMode: .fit).frame(width: 36, height: 35)
                    Text("种子").font(.system(size: 10, weight: .bold))
                }.frame(width: 55, height: 56).background(toolBackground(!wateringMode))
            }.buttonStyle(.plain).help("选择种子，点击空田播种")
            Button(action: model.harvestAll) {
                HStack(spacing: 8) {
                    Image(systemName: "basket.fill").font(.system(size: 23, weight: .bold))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("收获满满").font(.system(size: 13, weight: .heavy))
                        Text(model.matureCount > 0 ? "\(model.matureCount) 块田地已成熟" : "等待下一次丰收").font(.system(size: 9))
                    }
                }.padding(.horizontal, 14).frame(height: 56)
                    .background(toolBackground(model.matureCount > 0))
            }.buttonStyle(.plain).disabled(model.matureCount == 0)
            beltTool("布置", icon: "paintbrush.pointed.fill") { model.openJournal("布置") }
            beltTool("手记", icon: "book.closed.fill") { model.openJournal("图鉴") }
            beltTool("专注", icon: "hourglass") {
                model.openJournal("专注")
            }
        }.padding(8).background(WoodPlaque())
    }

    private var seedTray: some View {
        HStack(spacing: 5) {
            ForEach(model.crops) { crop in
                let unlocked = model.state.unlockedCropIDs.contains(crop.id)
                Button {
                    if unlocked { model.selectCrop(id: crop.id); selectedSeedTray = false }
                    else { model.openJournal("集市") }
                } label: {
                    VStack(spacing: 2) {
                        ArtImage(name: "\(crop.id)_stage_4", contentMode: .fit).frame(width: 38, height: 40).saturation(unlocked ? 1 : 0)
                        Text(unlocked ? crop.displayName : "未解锁").font(.system(size: 9, weight: .bold))
                    }.frame(width: 54, height: 57).opacity(unlocked ? 1 : 0.55)
                }.buttonStyle(.plain)
            }
        }.padding(10).background(WoodPlaque())
    }

    private var decorationWorld: some View {
        let points: [CGPoint] = [.init(x: 246, y: 172), .init(x: 913, y: 390), .init(x: 820, y: 211), .init(x: 179, y: 457), .init(x: 770, y: 568), .init(x: 945, y: 543)]
        return ForEach(0..<6) { slot in
            let item = FarmDecoration.all.first { $0.id == model.state.progression.decorationSlots[String(slot)] }
            Group {
                if let item {
                    Button { if model.isDecorating { model.placeDecoration(slot: slot) } else { model.openJournal("布置") } } label: {
                        DecorationArt(item: item).frame(width: 93, height: 93)
                            .shadow(color: .black.opacity(0.17), radius: 3, y: 4)
                    }.buttonStyle(.plain).help(item.name)
                } else if model.isDecorating {
                    Button { model.placeDecoration(slot: slot) } label: {
                        Circle().strokeBorder(parchment, style: StrokeStyle(lineWidth: 3, dash: [5])).frame(width: 56, height: 35)
                    }.buttonStyle(.plain).help("布置位置 \(slot + 1)")
                }
            }.position(points[slot])
        }
    }

    private func worldEntrance(_ name: String, icon: String, at point: CGPoint, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(name, systemImage: icon).font(.system(size: 11, weight: .heavy)).padding(.horizontal, 12).padding(.vertical, 8).background(WoodPlaque())
        }.buttonStyle(.plain).position(point).help(name)
    }
    private func tinyButton(_ name: String, _ icon: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.system(size: 12, weight: .bold)).frame(width: 30, height: 30).background(toolBackground(active)) }
            .buttonStyle(.plain).help(name).accessibilityLabel(name)
    }
    private func beltTool(_ name: String, icon: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) { Image(systemName: icon).font(.system(size: 21, weight: .semibold)); Text(name).font(.system(size: 10, weight: .bold)) }
                .frame(width: 55, height: 56).background(toolBackground(active))
        }.buttonStyle(.plain).help(name)
    }
    private func toolBackground(_ active: Bool) -> some View {
        RoundedRectangle(cornerRadius: 9).fill(active ? Color(red: 0.91, green: 0.71, blue: 0.32) : parchment.opacity(0.5))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(bark.opacity(active ? 0.7 : 0.18), lineWidth: active ? 2 : 1))
    }
    private var sceneTint: Color {
        switch model.windowSettings.scene {
        case "夜晚": return Color(red: 0.02, green: 0.09, blue: 0.3).opacity(0.55)
        case "黄昏": return Color.orange.opacity(0.19)
        default: return .clear
        }
    }
}

struct WoodPlaque: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.77), Color(red: 0.90, green: 0.77, blue: 0.51)], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(bark.opacity(0.85), lineWidth: 2))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.65), lineWidth: 1).padding(4))
            .shadow(color: Color(red: 0.24, green: 0.17, blue: 0.08).opacity(0.35), radius: 0, y: 4)
    }
}

struct MeadowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.caption.bold()).foregroundStyle(bark).padding(8).background(WoodPlaque())
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}

private struct MeadowPlacement: Identifiable {
    let key: KeyboardKeyDefinition
    let rect: CGRect
    var id: String { key.keyID }
}
private enum MeadowLayout {
    static let plots: [MeadowPlacement] = MacKeyboardLayout.rows.enumerated().flatMap { row, keys in
        let unit: CGFloat = 43
        let gap: CGFloat = 3
        let width = keys.reduce(CGFloat.zero) { $0 + CGFloat($1.keyCode == 49 ? 4.8 : $1.widthUnits) * unit } + CGFloat(keys.count - 1) * gap
        var x = (760 - width) / 2
        return keys.map { key in
            let w = CGFloat(key.keyCode == 49 ? 4.8 : key.widthUnits) * unit
            defer { x += w + gap }
            return MeadowPlacement(key: key, rect: CGRect(x: x, y: 8 + CGFloat(row) * 52, width: w, height: 54))
        }
    }
}

private struct MeadowCropTile: View {
    let plot: KeyPlotState
    let crop: CropDefinition
    let showKey: Bool
    let hovered: Bool
    let action: () -> Void
    @State private var bounce = false
    private var progress: Double { min(1, Double(plot.progress) / Double(crop.growRequirement)) }
    private var mature: Bool { progress >= 1 }
    var body: some View {
        Button(action: action) {
            GeometryReader { geometry in
                ZStack(alignment: .bottom) {
                    ArtImage(name: "key_soil_fill_stage_1", contentMode: .fill)
                        .frame(width: geometry.size.width, height: 25).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color(red: 0.38, green: 0.24, blue: 0.11).opacity(0.5)))
                        .shadow(color: .black.opacity(0.14), radius: 1, y: 3)
                    let stage = max(1, min(4, Int(ceil(progress * 4))))
                    HStack(spacing: -7) {
                        ForEach(0..<max(1, Int(geometry.size.width / 48)), id: \.self) { _ in
                            ArtImage(name: "\(crop.id)_stage_\(stage)", contentMode: .fit)
                                .frame(width: mature ? 56 : 49, height: mature ? 76 : 64)
                        }
                    }.frame(maxWidth: .infinity).offset(y: -5)
                        .scaleEffect(bounce ? 1.2 : hovered ? 1.1 : 1, anchor: .bottom)
                        .shadow(color: .black.opacity(0.20), radius: 1, y: 3)
                    if mature {
                        Text("✦").font(.system(size: 12, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.9, blue: 0.46))
                            .shadow(color: .brown.opacity(0.7), radius: 1).offset(x: geometry.size.width * 0.35, y: -36)
                    }
                    if showKey || hovered {
                        Text(plot.keyLabel).font(.system(size: 9, weight: .bold)).foregroundStyle(parchment)
                            .padding(.horizontal, 4).padding(.vertical, 1).background(bark.opacity(0.8), in: Capsule()).offset(y: 7)
                    }
                    if bounce && !mature {
                        Image(systemName: "drop.fill").font(.system(size: 15)).foregroundStyle(Color.cyan).offset(y: -45)
                    }
                }.frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottom)
            }
        }.buttonStyle(.plain)
        .contentShape(Rectangle())
        .accessibilityLabel("\(plot.keyLabel) 田地 · \(crop.displayName)")
        .accessibilityValue(mature ? "成熟，点击收获" : "生长 \(Int(progress * 100))%，点击浇水")
        .onChange(of: plot.progress) { _, _ in
            bounce = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { bounce = false }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.45), value: bounce)
        .animation(.easeOut(duration: 0.12), value: hovered)
    }
}

private struct MeadowAtmosphere: View {
    var night: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: CommandLine.arguments.contains("--snapshot"))) { timeline in
            let t = CommandLine.arguments.contains("--snapshot") ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                for i in 0..<14 {
                    let phase = Double(i) * 2.4
                    let x = (Double(i * 79) + t * 6).truncatingRemainder(dividingBy: size.width)
                    let y = 110 + Double(i * 41 % 420) + sin(t * 0.7 + phase) * 14
                    let rect = CGRect(x: x, y: y, width: night ? 3 : 5, height: night ? 3 : 2)
                    context.fill(Path(ellipseIn: rect), with: .color(night ? .yellow.opacity(0.6 + sin(t + phase) * 0.3) : .white.opacity(0.5)))
                }
            }
        }
    }
}
