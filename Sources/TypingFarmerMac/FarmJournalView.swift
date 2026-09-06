import AppKit
import SwiftUI
import Charts
import TypingFarmerCore

struct DecorationArt: View {
    let item: FarmDecoration
    private static var cache: [Int: NSImage] = [:]
    var body: some View {
        if let image = sprite {
            Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
        }
    }
    private var sprite: NSImage? {
        if let image = Self.cache[item.atlasIndex] { return image }
        guard let url = AppResources.bundle.url(forResource: "decorations_atlas", withExtension: "png"),
              let source = NSImage(contentsOf: url),
              let cg = source.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let w = cg.width / 3, h = cg.height / 2
        guard let cell = cg.cropping(to: CGRect(x: (item.atlasIndex % 3) * w, y: (item.atlasIndex / 3) * h, width: w, height: h)) else { return nil }
        let image = NSImage(cgImage: cell, size: NSSize(width: w, height: h))
        Self.cache[item.atlasIndex] = image
        return image
    }
}

struct FarmJournalView: View {
    @ObservedObject var model: AppViewModel
    private var tabs: [String] { ["专注", "设置"].contains(model.journalTab) ? ["专注", "设置"] : ["集市", "布置", "图鉴", "目标", "统计"] }
    private let ink = Color(red: 0.23, green: 0.29, blue: 0.19)
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.journalTab == "集市" ? "欢迎来到种子小铺" : "我的农场手记").font(.system(size: 25, weight: .bold, design: .serif))
                    Text("一点点耕耘，一天天丰盛。") .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Label("\(model.state.coins)", systemImage: "circle.fill").foregroundStyle(.brown).font(.title3.bold())
                Button { model.isJournalPresented = false } label: { Image(systemName: "xmark").frame(width: 26, height: 26) }
                    .buttonStyle(.plain).keyboardShortcut(.cancelAction).accessibilityLabel("关闭农场手记")
            }.padding(24)
            HStack(spacing: 5) {
                ForEach(tabs, id: \.self) { tab in
                    Button { model.journalTab = tab } label: {
                        Text(tab).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(model.journalTab == tab ? Color.white : .clear, in: RoundedRectangle(cornerRadius: 8))
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 22).padding(.bottom, 12)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    switch model.journalTab {
                    case "专注":
                        FocusPanel(model: model)
                        TaskPanel(model: model)
                    case "设置":
                        PermissionSettingsPanel(model: model)
                        SettingsPanel(model: model)
                    case "布置": decorations
                    case "图鉴": collection
                    case "目标": objectives
                    case "统计": statistics
                    default: marketplace
                    }
                }.padding(24)
            }
            if let message = model.activityMessage {
                Text(message).font(.caption.weight(.semibold)).padding(10).frame(maxWidth: .infinity).background(.green.opacity(0.1))
            }
        }
        .foregroundStyle(ink)
        .background(Color(red: 0.98, green: 0.91, blue: 0.72))
        .frame(width: 660, height: 580)
        .environment(\.colorScheme, .light)
    }

    private var marketplace: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading("种子铺", "解锁永久种子 · 收获后自动补种当前选择的作物")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(model.crops) { crop in
                    card {
                        HStack {
                            ArtImage(name: "\(crop.id)_stage_4", contentMode: .fit).frame(width: 60, height: 60)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(crop.displayName).font(.headline)
                                Text("\(crop.growRequirement) 生长 · 售价 \(model.engine.salePrice(for: crop))").font(.caption).foregroundStyle(.secondary)
                                let unlocked = model.state.unlockedCropIDs.contains(crop.id)
                                Button(unlocked ? (model.state.selectedCropID == crop.id ? "已装备" : "选择种子") : "解锁 · \(crop.unlockPrice) 金币") {
                                    if unlocked { model.selectCrop(id: crop.id) } else { model.unlockCrop(id: crop.id) }
                                }.disabled(!unlocked && model.state.coins < crop.unlockPrice)
                            }
                        }
                    }
                }
            }
            heading("让农场更丰盛", "永久升级，对每一块田地生效")
            ForEach(FarmUpgrade.all) { item in
                let level = model.state.progression.upgrades[item.id, default: 0]
                card {
                    HStack(spacing: 14) {
                        Image(systemName: item.symbol).font(.title2).frame(width: 34).foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(item.name)  \(level)/\(item.maxLevel)").font(.headline)
                            Text(item.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(level == item.maxLevel ? "已满级" : "升级 · \(item.price(level: level))") { model.buyUpgrade(item.id) }
                            .disabled(level == item.maxLevel || model.state.coins < item.price(level: level))
                    }
                }
            }
            heading("动物伙伴", "伙伴会在田间散步，定时替你收获成熟作物")
            ForEach(model.petDefinitions) { pet in
                card {
                    HStack {
                        ArtImage(name: "\(pet.assetPrefix)_idle", contentMode: .fit).frame(width: 48, height: 48)
                        Text(pet.displayName).font(.headline)
                        Text("已领养 \(model.state.adoptedPets.filter { $0.definitionID == pet.id }.count) 只").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("领养 · \(pet.adoptionPrice)") { model.adoptPet(definitionID: pet.id) }.disabled(model.state.coins < pet.adoptionPrice)
                    }
                }
            }
        }.buttonStyle(MeadowButtonStyle())
    }

    private var decorations: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading("你的小小天地", "购买后自动摆入空位；选择装饰，再点击农场下方的位置移动它。")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(FarmDecoration.all) { item in
                    let owned = model.state.progression.ownedDecorations.contains(item.id)
                    card {
                        VStack(spacing: 8) {
                            DecorationArt(item: item).frame(height: 104)
                            Text(item.name).font(.headline)
                            Text(item.detail).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                            Button(owned ? "摆放 / 移动" : "购买 · \(item.price)") {
                                if owned {
                                    model.selectedDecorationID = item.id
                                    model.isDecorating = true
                                    model.isJournalPresented = false
                                } else { model.buyDecoration(item.id) }
                            }.disabled(!owned && model.state.coins < item.price)
                        }.frame(maxWidth: .infinity)
                    }
                }
            }
            Button("收起装饰") {
                model.selectedDecorationID = nil
                model.isDecorating = true
                model.isJournalPresented = false
            }
        }.buttonStyle(MeadowButtonStyle())
    }

    private var collection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("作物图鉴", "收获记录会永久保留；进度从本次版本开始累计。")
            ForEach(model.crops) { crop in
                let unlocked = model.state.unlockedCropIDs.contains(crop.id)
                card {
                    HStack(spacing: 14) {
                        ForEach(1...crop.stageCount, id: \.self) { stage in
                            ArtImage(name: "\(crop.id)_stage_\(stage)", contentMode: .fit)
                                .frame(width: 48, height: 52).saturation(unlocked ? 1 : 0).opacity(unlocked ? 1 : 0.35)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            Text(crop.displayName).font(.headline)
                            Text(unlocked ? "累计收获 \(model.state.progression.harvests[crop.id, default: 0]) 次" : "尚未解锁").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            heading("伙伴们", "\(model.state.adoptedPets.count) 位伙伴，和你一起照料农场")
            HStack {
                ForEach(Array(model.state.adoptedPets.prefix(10))) { pet in
                    ArtImage(name: "pet_\(pet.definitionID)_idle", contentMode: .fit).frame(width: 45, height: 55)
                }
            }
        }
    }

    private var objectives: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("今日委托", "每日零点刷新 · 完成后领取金币和 20 经验")
            ForEach(model.engine.dailyObjectives()) { objective in objectiveRow(objective, daily: true) }
            heading("成长里程碑", "永久成就 · 每项奖励只能领取一次")
            ForEach(model.engine.achievementObjectives) { objective in objectiveRow(objective, daily: false) }
        }
    }

    private func objectiveRow(_ item: FarmObjective, daily: Bool) -> some View {
        card {
            HStack(spacing: 14) {
                Image(systemName: item.claimed ? "checkmark.seal.fill" : item.complete ? "gift.fill" : "leaf")
                    .foregroundStyle(item.complete ? .green : .secondary).frame(width: 25)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(item.name).font(.subheadline.bold())
                        Spacer()
                        Text("\(min(item.current, item.target))/\(item.target)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    ProgressView(value: item.fraction).tint(.green)
                }
                Button(item.claimed ? "已领取" : "+\(item.reward) 金币") { model.claimObjective(item.id, daily: daily) }
                    .buttonStyle(MeadowButtonStyle()).disabled(item.claimed || !item.complete).frame(width: 100)
            }
        }
    }

    private var statistics: some View {
        VStack(alignment: .leading, spacing: 18) {
            heading("耕耘的足迹", "键鼠次数只代表活动量，不评判你的工作效率。")
            HStack(spacing: 12) {
                metric("今日按键", model.todayStats.keyboardCount)
                metric("今日点击", model.todayStats.mouseCount)
                metric("今日专注", model.todayStats.focusSessions)
                metric("累计收获", model.state.progression.totalHarvests)
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("最近七天").font(.headline)
                    Chart(recentDays, id: \.day) { entry in
                        BarMark(x: .value("日期", entry.day), y: .value("输入", entry.keyboard)).foregroundStyle(Color.green.opacity(0.75))
                        BarMark(x: .value("日期", entry.day), y: .value("输入", entry.mouse)).foregroundStyle(Color.orange.opacity(0.7))
                    }.frame(height: 145)
                    Text("绿色：键盘   ·   橙色：鼠标").font(.caption2).foregroundStyle(.secondary)
                }
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("今日每小时输入").font(.headline)
                    let hours = model.state.progression.hourlyInputs[DateKey.key(for: Date())] ?? Array(repeating: 0, count: 24)
                    Chart(Array(hours.enumerated()), id: \.offset) { hour in
                        BarMark(x: .value("小时", hour.offset), y: .value("次数", hour.element)).foregroundStyle(Color.green.opacity(0.65))
                    }.chartXScale(domain: 0...23).frame(height: 110)
                }
            }
            card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("键位热力图 · 累计").font(.headline)
                    let peak = max(1, model.state.progression.keyCounts.values.max() ?? 1)
                    ForEach(Array(KeyboardLayout.rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 3) {
                            ForEach(row) { key in
                                let count = model.state.progression.keyCounts[String(key.keyCode), default: 0]
                                Text(key.label).font(.system(size: 8, weight: .semibold))
                                    .frame(maxWidth: .infinity).frame(height: 23)
                                    .background(.green.opacity(0.08 + 0.75 * Double(count) / Double(peak)), in: RoundedRectangle(cornerRadius: 3))
                                    .help("\(key.label)：\(count) 次")
                            }
                        }
                    }
                    Text("更深的绿色表示更多按键。小时分布和热力图从本版本开始记录。")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var recentDays: [(day: String, keyboard: Int, mouse: Int)] {
        (-6...0).map { offset in
            let date = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
            let key = DateKey.key(for: date)
            let stats = model.state.dailyStats[key]
            return (String(key.suffix(5)), stats?.keyboardCount ?? 0, stats?.mouseCount ?? 0)
        }
    }
    private func metric(_ title: String, _ value: Int) -> some View {
        card {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(value)").font(.title2.bold().monospacedDigit())
                Text(title).font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    private func heading(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.title3.bold())
            Text(subtitle).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content().padding(13).background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(ink.opacity(0.08)))
    }
}
