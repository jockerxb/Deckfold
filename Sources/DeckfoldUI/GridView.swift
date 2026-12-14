import AppKit
import DeckfoldCore

/// 横向分页网格。只负责显示、翻页和命中计算，不改数据。
final class GridView: NSView {
    private(set) var pages: [[Tile]] = []
    private let strip = FlippedView()
    private(set) var views: [UUID: TileView] = [:]
    private(set) var page = 0
    var onPageChange: (() -> Void)?
    var onActivate: ((Tile) -> Void)?
    var hiddenID: UUID? { didSet { for (id, v) in views { v.alphaValue = id == hiddenID ? 0 : 1 } } }
    var selectedID: UUID? { didSet { for (id, v) in views { v.selected = id == selectedID } } }

    override var isFlipped: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer!.masksToBounds = true
        strip.wantsLayer = true
        addSubview(strip)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }

    var rowsInUse = Layout.rows
    var contentInset: CGFloat = 0
    private var cell: NSSize {
        NSSize(width: (bounds.width - 2 * contentInset) / CGFloat(Layout.columns), height: bounds.height / CGFloat(rowsInUse))
    }
    private var iconSize: CGFloat { min(cell.width * 0.6, cell.height - 44, 112).rounded() }
    /// 最后一排名字的底边（本视图坐标）。图标 + 名字在格子里上下居中，见 TileView.iconFrame
    var lastLabelBottom: CGFloat {
        CGFloat(rowsInUse) * cell.height - max(0, (cell.height - iconSize - 26) / 2) - 2
    }
    private var lastSize = NSSize.zero

    func setPages(_ new: [[Tile]], animated: Bool) {
        pages = new.isEmpty ? [[]] : new
        let ids = Set(pages.joined().map(\.id))
        for (id, v) in views where !ids.contains(id) { v.removeFromSuperview(); views[id] = nil }
        for t in pages.joined() {
            if let v = views[t.id] { v.update(t) } else {
                let v = TileView(t)
                v.alphaValue = t.id == hiddenID ? 0 : 1
                v.selected = t.id == selectedID
                v.onPress = { [weak self, weak v] in if let v { self?.onActivate?(v.tile) } }
                views[t.id] = v
                strip.addSubview(v)
            }
        }
        place(animated: animated)
        if page >= pages.count { go(to: pages.count - 1, animated: animated) }
        onPageChange?()
    }

    override func layout() {
        super.layout()
        guard bounds.size != lastSize else { return }
        lastSize = bounds.size
        place(animated: false)
        setOffset(CGFloat(page) * bounds.width)
    }

    private func place(animated: Bool) {
        strip.setFrameSize(NSSize(width: bounds.width * CGFloat(max(1, pages.count)), height: bounds.height))
        let s = iconSize
        for (p, page) in pages.enumerated() {
            for (i, t) in page.enumerated() {
                guard let v = views[t.id] else { continue }
                let f = cellFrame(page: p, slot: i)
                // 正被拖着的那个是隐形的，直接就位，省得松手时它还在飘
                if animated, v.frame.size == f.size, t.id != hiddenID {
                    if v.frame.origin != f.origin { Spring.move(v) { v.setFrameOrigin(f.origin) } }
                } else {
                    v.layer?.removeAllAnimations()
                    v.layoutTile(frame: f, iconSize: s)
                }
            }
        }
    }

    private func cellFrame(page p: Int, slot i: Int) -> NSRect {
        NSRect(x: CGFloat(p) * bounds.width + contentInset + CGFloat(i % Layout.columns) * cell.width,
               y: CGFloat(i / Layout.columns) * cell.height, width: cell.width, height: cell.height)
    }

    // MARK: 命中

    /// p 为本视图坐标。
    func tile(at p: NSPoint) -> TileView? {
        guard bounds.contains(p), pages.indices.contains(page) else { return nil }
        for (i, t) in pages[page].enumerated() {
            guard let v = views[t.id], t.id != hiddenID else { continue }
            let c = cellFrame(page: 0, slot: i)
            let hit = NSRect(x: c.midX - iconSize / 2, y: c.minY + v.iconFrame.minY, width: iconSize, height: iconSize + 24)
            if hit.contains(p) { return v }
        }
        return nil
    }

    enum Drop: Equatable { case onto(UUID), slot(Int) }

    /// 拖拽落点：图标中心区是合并，其余是插入位置。dragged 自己占的格子不算目标。
    func drop(at p: NSPoint, dragged: UUID, canMerge: Bool) -> Drop {
        let col = max(0, min(Layout.columns - 1, Int((p.x - contentInset) / cell.width)))
        let row = max(0, min(rowsInUse - 1, Int(p.y / cell.height)))
        let i = row * Layout.columns + col
        let items = pages.indices.contains(page) ? pages[page] : []
        let own = items.firstIndex { $0.id == dragged }
        let others = items.count - (own == nil ? 0 : 1)
        guard i < items.count else { return .slot(others) }
        if i == own { return .slot(i) }
        let c = cellFrame(page: 0, slot: i)
        let iconMidY = c.minY + (views[items[i].id]?.iconFrame.midY ?? cell.height / 2)
        if canMerge, abs(p.x - c.midX) < iconSize * 0.36, abs(p.y - iconMidY) < iconSize * 0.4 { return .onto(items[i].id) }
        // 落点是“移走 dragged 之后”的序号
        let right = p.x > c.midX
        if let own, own < i { return .slot(right ? i : i - 1) }
        return .slot(right ? i + 1 : i)
    }

    func frameOfTile(_ id: UUID, in v: NSView) -> NSRect? { views[id].map { strip.convert($0.frame, to: v) } }

    // MARK: 翻页

    private var offset: CGFloat { -strip.frame.minX }
    private func setOffset(_ x: CGFloat) {
        strip.layer?.removeAllAnimations()
        strip.setFrameOrigin(NSPoint(x: -x, y: 0))
    }

    func go(to p: Int, animated: Bool) {
        let target = max(0, min(pages.count - 1, p))
        let changed = target != page
        page = target
        let x = CGFloat(target) * bounds.width
        if animated, window != nil {
            Spring.move(strip, Spring.page) { strip.setFrameOrigin(NSPoint(x: -x, y: 0)) }
        } else { setOffset(x) }
        if changed { onPageChange?() }
    }

    private var swipeStart: CGFloat = 0
    private var swipeDelta: CGFloat = 0
    private(set) var swiping = false

    /// 翻页动画没停时又滑：从眼前看到的位置接着走，不跳。
    func beginSwipe() {
        swiping = true
        swipeDelta = 0
        swipeStart = offset
        if let l = strip.layer, let shown = l.presentation() { swipeStart += l.position.x - shown.position.x }
    }
    func swipe(by dx: CGFloat) {
        guard swiping else { return }
        swipeDelta += dx
        var x = swipeStart - swipeDelta
        let maxX = CGFloat(pages.count - 1) * bounds.width
        if x < 0 { x *= 0.3 } else if x > maxX { x = maxX + (x - maxX) * 0.3 } // 两端阻尼
        setOffset(x)
    }
    /// velocity：松手前最后的横向位移，快速轻扫也算翻页。
    func endSwipe(velocity: CGFloat) {
        guard swiping else { return }
        swiping = false
        var p = page
        if abs(swipeDelta) > bounds.width * 0.25 || (abs(velocity) > 6 && velocity * swipeDelta > 0) { p += swipeDelta < 0 ? 1 : -1 }
        go(to: p, animated: true)
    }

    private var wheelSum: CGFloat = 0, wheelTime: TimeInterval = 0, lastDX: CGFloat = 0
    private var axisLocked: Bool?   // true = 横向

    func handleScroll(_ e: NSEvent) {
        if e.phase.isEmpty && e.momentumPhase.isEmpty { // 普通滚轮：滚一格翻一页
            if e.timestamp - wheelTime > 0.35 { wheelSum = 0 } else if wheelSum == .infinity { return }
            let d = abs(e.scrollingDeltaX) > abs(e.scrollingDeltaY) ? e.scrollingDeltaX : e.scrollingDeltaY
            wheelTime = e.timestamp
            wheelSum += d
            if abs(wheelSum) >= 1 {
                go(to: page + (wheelSum < 0 ? 1 : -1), animated: true)
                wheelSum = .infinity
            }
            return
        }
        guard e.momentumPhase.isEmpty else { return } // 惯性由翻页动画代替
        if e.phase.contains(.began) { axisLocked = nil; lastDX = 0 }
        if e.phase.contains(.ended) || e.phase.contains(.cancelled) { endSwipe(velocity: lastDX); axisLocked = nil; return }
        if axisLocked == nil, e.scrollingDeltaX != 0 || e.scrollingDeltaY != 0 {
            axisLocked = abs(e.scrollingDeltaX) >= abs(e.scrollingDeltaY)
            if axisLocked == true { beginSwipe() }
        }
        if axisLocked == true { swipe(by: e.scrollingDeltaX); lastDX = e.scrollingDeltaX }
    }

    // MARK: 键盘选择

    enum Direction { case left, right, up, down }
    func moveSelection(_ d: Direction) {
        guard pages.indices.contains(page), !pages[page].isEmpty else { return }
        guard let cur = selectedID, let i = pages[page].firstIndex(where: { $0.id == cur }) else {
            selectedID = pages[page][0].id; return
        }
        let n = pages[page].count, c = Layout.columns
        var p = page, j = i
        switch d {
        case .left: j -= 1
        case .right: j += 1
        case .up: j = i - c >= 0 ? i - c : i
        case .down: j = i + c < n ? i + c : (i / c < (n - 1) / c ? n - 1 : i)
        }
        if j < 0 { guard p > 0, !pages[p - 1].isEmpty else { return }; p -= 1; j = pages[p].count - 1 }
        else if j >= n { guard p + 1 < pages.count, !pages[p + 1].isEmpty else { return }; p += 1; j = 0 }
        if p != page { go(to: p, animated: true) }
        selectedID = pages[p][j].id
    }
    var selectedTile: Tile? { selectedID.flatMap { views[$0]?.tile } }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

/// 页码圆点。
final class DotsView: NSView {
    var count = 1 { didSet { needsDisplay = true } }
    var current = 0 { didSet { needsDisplay = true } }
    var onPick: ((Int) -> Void)?
    private let spacing: CGFloat = 20
    private func center(_ i: Int) -> CGFloat { bounds.midX + (CGFloat(i) - CGFloat(count - 1) / 2) * spacing }

    override func draw(_ r: NSRect) {
        guard count > 1 else { return }
        for i in 0..<count {
            NSColor.white.withAlphaComponent(i == current ? 0.95 : 0.4).setFill()
            NSBezierPath(ovalIn: NSRect(x: center(i) - 4, y: bounds.midY - 4, width: 8, height: 8)).fill()
        }
    }
    /// p 为父视图坐标；点中返回 true。
    func pick(at p: NSPoint) -> Bool {
        guard count > 1, frame.contains(p) else { return false }
        let x = p.x - frame.minX
        guard let i = (0..<count).first(where: { abs(center($0) - x) <= spacing / 2 }) else { return false }
        onPick?(i)
        return true
    }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
}
