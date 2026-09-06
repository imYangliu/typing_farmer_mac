import AppKit
import SwiftUI
import TypingFarmerCore
import TypingFarmerMacSupport

struct FarmGameWindowView: View {
    @ObservedObject var model: AppViewModel
    var body: some View { MeadowGameView(model: model) }
}

struct FarmControlPanelView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ArtImage(name: "farm_background", contentMode: .fill)
                    .overlay(Color(red: 0.42, green: 0.31, blue: 0.10).opacity(0.42))

                SidePanelView(model: model)
                    .frame(
                        width: max(1, geometry.size.width - 24),
                        height: max(1, geometry.size.height - 24)
                    )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
        .frame(minWidth: 320, minHeight: 560)
    }
}

private struct SidePanelView: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GeometryReader { geometry in
            let contentWidth = max(1, geometry.size.width - 22)

            VStack(spacing: 10) {
                Picker("面板分类", selection: $model.selectedTab) {
                    ForEach(AppTab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: contentWidth)
                .accessibilityLabel(Text("农场面板分类"))
                .accessibilityValue(Text(model.selectedTab.rawValue))
                .accessibilityHint(Text("切换农场、专注或设置内容"))

                ScrollView(.vertical, showsIndicators: false) {
                    selectedContent
                        .frame(width: contentWidth, alignment: .topLeading)
                        .padding(.bottom, 2)
                }
                .frame(width: contentWidth)
                .frame(maxHeight: .infinity)
                .clipped()
                .id(model.selectedTab)
            }
            .frame(width: contentWidth)
            .padding(11)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .top)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.93, blue: 0.70).opacity(0.78),
                                Color(red: 0.87, green: 0.74, blue: 0.44).opacity(0.84)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
            )
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.52, green: 0.34, blue: 0.12).opacity(0.22), lineWidth: 1))
            .clipped()
        }
    }

    @ViewBuilder
    private var selectedContent: some View {
        VStack(spacing: 8) {
            switch model.selectedTab {
            case .farm:
                Button("打开农场手记 · 集市 / 布置 / 图鉴 / 目标 / 统计") { model.openJournal() }
                    .buttonStyle(.bordered)
                StatsPanel(stats: model.todayStats)
                ShopPanel(model: model)
                PetPanel(model: model)
            case .focus:
                FocusPanel(model: model)
                TaskPanel(model: model)
            case .settings:
                PermissionSettingsPanel(model: model)
                SettingsPanel(model: model)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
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
                    Text("次输入")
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
                        crop: model.pricedCrop(crop),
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

private struct PetPanel: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GamePanel(title: "宠物屋") {
            VStack(spacing: 8) {
                HStack {
                    Text("已领养 \(model.state.adoptedPets.count) 只")
                        .font(.caption.weight(.heavy))
                    Spacer(minLength: 0)
                    Text("自动收获")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(Array(model.state.adoptedPets.enumerated()), id: \.element.id) { index, pet in
                            if let definition = model.petDefinition(for: pet) {
                                AdoptedPetBadge(definition: definition, index: index)
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
                .frame(height: 58)

                ForEach(model.petDefinitions) { definition in
                    PetAdoptionRow(
                        definition: definition,
                        ownedCount: model.state.adoptedPets.filter { $0.definitionID == definition.id }.count,
                        canAdopt: model.state.coins >= definition.adoptionPrice,
                        onAdopt: { model.adoptPet(definitionID: definition.id) }
                    )
                }
            }
        }
    }
}

private struct AdoptedPetBadge: View {
    var definition: PetDefinition
    var index: Int

    var body: some View {
        VStack(spacing: 2) {
            ArtImage(name: "\(definition.assetPrefix)_idle", contentMode: .fit)
                .frame(width: 42, height: 42)
            Text("\(definition.species.displayName) \(index + 1)")
                .font(.caption2.weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(width: 68, height: 56)
        .background(Color.white.opacity(0.30))
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.16), lineWidth: 1))
    }
}

private struct PetAdoptionRow: View {
    var definition: PetDefinition
    var ownedCount: Int
    var canAdopt: Bool
    var onAdopt: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            ArtImage(name: "\(definition.assetPrefix)_idle", contentMode: .fit)
                .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 1) {
                Text(definition.displayName)
                    .font(.subheadline.weight(.heavy))
                    .lineLimit(1)
                Text("已拥有 \(ownedCount)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                onAdopt()
            } label: {
                HStack(spacing: 3) {
                    ArtImage(name: "coin", contentMode: .fit)
                        .frame(width: 14, height: 14)
                    Text("\(definition.adoptionPrice)")
                }
                .font(.caption.weight(.heavy).monospacedDigit())
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
            }
            .buttonStyle(GameSmallButtonStyle(isProminent: canAdopt))
            .disabled(!canAdopt)
            .help("领养\(definition.displayName)")
        }
        .padding(7)
        .background(Color.white.opacity(0.28))
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.12), lineWidth: 1))
    }
}

struct FocusPanel: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GamePanel(title: model.isBreak ? "休息时间" : "番茄钟") {
            VStack(spacing: 8) {
                HStack {
                    Button("短休息 5 分钟") { model.startBreak(minutes: 5) }
                    Button("长休息 15 分钟") { model.startBreak(minutes: 15) }
                }.buttonStyle(.bordered).font(.caption).disabled(model.pomodoro.isRunning)
                Text(model.pomodoro.formattedRemainingTime)
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.34))
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                HStack(spacing: 5) {
                    ArtImage(name: "coin", contentMode: .fit)
                        .frame(width: 16, height: 16)
                    Text(model.isBreak ? "休息不计入专注统计，也不发放金币" : "完成一轮奖励 \(FarmEngine.focusSessionReward) 金币")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if model.lastFocusReward > 0 {
                        Spacer(minLength: 4)
                        Text("已收获 +\(model.lastFocusReward)")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(Color.green)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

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

struct TaskPanel: View {
    @ObservedObject var model: AppViewModel

    private var canAddTask: Bool {
        !model.newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        GamePanel(title: "任务清单") {
            VStack(spacing: 8) {
                HStack(spacing: 7) {
                    TextField("输入一件要完成的小事", text: $model.newTaskTitle)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit {
                            model.addTask()
                        }
                        .accessibilityLabel(Text("新任务名称"))
                        .accessibilityHint(Text("输入后按 Return 添加任务"))

                    Button {
                        model.addTask()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .heavy))
                            .frame(width: 22, height: 18)
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: canAddTask))
                    .disabled(!canAddTask)
                    .help("添加任务")
                    .accessibilityLabel(Text("添加任务"))
                    .accessibilityValue(Text(canAddTask ? "可以添加" : "任务名称为空"))
                    .accessibilityHint(Text("将输入框中的内容加入任务清单"))
                }

                if model.state.tasks.isEmpty {
                    VStack(spacing: 5) {
                        Image(systemName: "checklist")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        Text("还没有任务")
                            .font(.subheadline.weight(.heavy))
                        Text("添加一件准备完成的小事，按 Return 即可保存。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                } else {
                    LazyVStack(spacing: 6) {
                        ForEach(model.state.tasks) { task in
                            TaskRow(
                                task: task,
                                onToggle: { model.toggleTask(id: task.id) },
                                onDelete: { model.deleteTask(id: task.id) }
                            )
                        }
                    }
                }
            }
        }
    }
}

private struct TaskRow: View {
    var task: FarmTask
    var onToggle: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onToggle) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(task.isDone ? Color.green : Color.secondary)
            }
            .buttonStyle(.plain)
            .help(task.isDone ? "标记为未完成" : "标记为已完成")
            .accessibilityLabel(Text(task.isDone ? "将\(task.title)标记为未完成" : "完成任务\(task.title)"))
            .accessibilityValue(Text(task.isDone ? "已完成" : "未完成"))
            .accessibilityHint(Text("切换任务完成状态"))

            Text(task.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(task.isDone ? Color.secondary : Color.primary)
                .strikethrough(task.isDone)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(Text(task.title))
                .accessibilityValue(Text(task.isDone ? "已完成" : "未完成"))

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .bold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("删除任务")
            .accessibilityLabel(Text("删除任务\(task.title)"))
            .accessibilityHint(Text("从任务清单中永久移除"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(Color.white.opacity(task.isDone ? 0.16 : 0.30))
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.12), lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
}

struct PermissionSettingsPanel: View {
    @ObservedObject var model: AppViewModel

    var body: some View {
        GamePanel(title: "输入权限") {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    Image(systemName: model.permissionStatus == .authorized ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                        .foregroundStyle(model.permissionStatus == .authorized ? Color.green : Color.orange)
                        .accessibilityHidden(true)
                    Text(model.permissionStatus.title)
                        .font(.subheadline.weight(.heavy))
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text("输入监听权限"))
                .accessibilityValue(Text(model.permissionStatus.title))

                Text("农场只记录事件次数与硬件键位，用来推动对应田地成长；不会记录你输入的文字。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button(model.permissionStatus == .authorized ? "权限已开启" : "开启权限") {
                        model.requestAccessibilityPermission()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: model.permissionStatus != .authorized))
                    .disabled(model.permissionStatus == .authorized)
                    .accessibilityHint(Text("打开 macOS 辅助功能授权提示"))

                    Button("刷新状态") {
                        model.refreshPermission()
                    }
                    .buttonStyle(GameSmallButtonStyle(isProminent: false))
                    .accessibilityLabel(Text("刷新输入权限状态"))
                    .accessibilityHint(Text("授权完成后检查当前状态"))
                }
            }
        }
    }
}

struct SettingsPanel: View {
    @ObservedObject var model: AppViewModel
    @State private var isResetConfirmationPresented = false

    var body: some View {
        GamePanel(title: "应用设置") {
            VStack(alignment: .leading, spacing: 8) {
                Picker("农场时光", selection: Binding(get: { model.windowSettings.scene }, set: { model.setScene($0) })) {
                    Text("白昼").tag("白昼")
                    Text("黄昏").tag("黄昏")
                    Text("夜晚").tag("夜晚")
                }
                Toggle("桌面迷你模式", isOn: Binding(get: { model.windowSettings.isCompact }, set: { model.setCompact($0) }))
                    .font(.caption.weight(.semibold))
                Toggle("窗口置顶", isOn: alwaysOnTopBinding)
                    .font(.caption.weight(.semibold))
                    .accessibilityHint(Text("让农场窗口保持在其他窗口上方"))

                Toggle("游戏音效", isOn: Binding(get: { model.windowSettings.isSoundEnabled }, set: { model.setSoundEnabled($0) }))
                    .font(.caption.weight(.semibold))
                Toggle("背景音乐", isOn: musicEnabledBinding)
                    .font(.caption.weight(.semibold))
                    .accessibilityHint(Text("仅在农场窗口可见时播放背景音乐"))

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
                    isResetConfirmationPresented = true
                }
                .buttonStyle(GameSmallButtonStyle(isProminent: false))
                .confirmationDialog(
                    "确定要重置农场吗？",
                    isPresented: $isResetConfirmationPresented,
                    titleVisibility: .visible
                ) {
                    Button("重置农场", role: .destructive) {
                        model.resetFarm()
                    }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("这会清除作物、金币、任务、统计与应用设置，且无法撤销。")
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
            get: { model.windowSettings.isAlwaysOnTop },
            set: { model.setAlwaysOnTop($0) }
        )
    }

    private var musicEnabledBinding: Binding<Bool> {
        Binding(
            get: { model.windowSettings.isMusicEnabled },
            set: { model.setMusicEnabled($0) }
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
        .frame(maxWidth: .infinity, alignment: .leading)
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

struct ArtImage: View {
    private static let imageCache = NSCache<NSString, NSImage>()

    enum ContentMode {
        case fit
        case fill
    }

    var name: String
    var contentMode: ContentMode

    @ViewBuilder
    var body: some View {
        if let image = loadImage(named: name) {
            switch contentMode {
            case .fit:
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            case .fill:
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            }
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
        if let cachedImage = Self.imageCache.object(forKey: name as NSString) {
            return cachedImage
        }
        let components = name.components(separatedBy: "_stage_")
        if components.count == 2,
           let row = ["carrot", "pumpkin", "sunflower", "eggplant"].firstIndex(of: components[0]),
           let stage = Int(components[1]), (1...4).contains(stage),
           let atlasURL = AppResources.bundle.url(forResource: "crops_expansion_atlas", withExtension: "png"),
           let atlas = NSImage(contentsOf: atlasURL),
           let cg = atlas.cgImage(forProposedRect: nil, context: nil, hints: nil),
           let cell = cg.cropping(to: CGRect(x: (stage - 1) * cg.width / 4, y: row * cg.height / 4, width: cg.width / 4, height: cg.height / 4)) {
            let image = NSImage(cgImage: cell, size: NSSize(width: cg.width / 4, height: cg.height / 4))
            Self.imageCache.setObject(image, forKey: name as NSString)
            return image
        }
        let url = AppResources.bundle.url(forResource: name, withExtension: "png")
            ?? AppResources.bundle.url(forResource: name, withExtension: "png", subdirectory: "Art")
        guard let url else {
            return nil
        }
        guard let image = NSImage(contentsOf: url) else {
            return nil
        }
        Self.imageCache.setObject(image, forKey: name as NSString)
        return image
    }
}

extension Notification.Name {
    static let typingFarmerHideWindow = Notification.Name("typingFarmerHideWindow")
}
