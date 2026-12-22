// CarWithin community edition • NS125LA home • 2026-12-22
import SwiftUI

struct HondaHomeState: Equatable {
    var vehicle = "NS125LA"
    var network = "等待连接"
    var audio = "暂无输出"
    var message = ""
    var active = false
    var waiting = false
    var connected = false
    var keep = false
}

final class HondaHomeModel: ObservableObject {
    @Published var state = HondaHomeState()
    enum Action { case power, settings, classic, status, audio, output, log, keep, display, vehicle }
    var send: (Action) -> Void = { _ in }
}

struct HondaHome: View {
    @ObservedObject var model: HondaHomeModel
    @State private var travel: CGFloat = 0
    private var s: HondaHomeState { model.state }
    private let ink = Color(red: 0.11, green: 0.16, blue: 0.22)
    private let blue = Color(red: 0.07, green: 0.35, blue: 0.75)
    private var powerLabel: String {
        s.waiting ? "滑动取消连接" : (s.active ? "滑动停止投屏" : "滑动启动投屏")
    }
    private func panel() -> some View {
        RoundedRectangle(cornerRadius: 21, style: .continuous)
            .fill(LinearGradient(colors: [.white.opacity(0.72), .white.opacity(0.30)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(RoundedRectangle(cornerRadius: 21).stroke(.white.opacity(0.38), lineWidth: 1))
    }
    private func icon(_ symbol: String, _ label: String, _ action: HondaHomeModel.Action) -> some View {
        Button { model.send(action) } label: {
            Image(systemName: symbol).font(.system(size: 20, weight: .medium)).frame(width: 44, height: 44)
        }.accessibilityLabel(label)
    }
    private var header: some View {
        VStack(spacing: 9) {
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    Text("CARWITHIN").font(.system(size: 10, weight: .bold)).tracking(1.8)
                    Text("HONDA").font(.system(size: 22, weight: .black, design: .serif))
                }
                Spacer()
                icon("wifi", "投屏设置", .output)
                icon("headphones", "声音设置", .audio)
                icon("gearshape", "设置", .settings)
            }
            HStack {
                Button { model.send(.vehicle) } label: {
                    HStack(spacing: 7) {
                        Circle().fill(s.connected ? Color.green : ink.opacity(0.28)).frame(width: 8, height: 8)
                        Text(s.vehicle).font(.system(size: 21, weight: .bold)).lineLimit(1)
                        Image(systemName: "chevron.down").font(.footnote.bold())
                    }.frame(minHeight: 35)
                }
                Spacer()
                Button("经典首页") { model.send(.classic) }.font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 12).padding(.vertical, 7).background(.white.opacity(0.35), in: Capsule())
            }
            HStack(alignment: .top, spacing: 12) {
                meter("wifi", s.network, "仪表 Wi-Fi", .output, false)
                meter("headphones", s.audio, "音频输出", .audio, true)
            }
        }.padding(.horizontal, 6)
    }
    private func meter(_ symbol: String, _ value: String, _ name: String, _ action: HondaHomeModel.Action, _ trailing: Bool) -> some View {
        Button { model.send(action) } label: {
            VStack(alignment: trailing ? .trailing : .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Image(systemName: symbol).foregroundColor(blue)
                    Text(value).lineLimit(1).minimumScaleFactor(0.65)
                }.font(.system(size: 18, weight: .semibold))
                Text(name).font(.system(size: 13)).opacity(0.74)
            }.frame(maxWidth: .infinity, alignment: trailing ? .trailing : .leading)
        }
    }
    private var slider: some View {
        GeometryReader { geo in
            let limit = max(1, geo.size.width - 52)
            ZStack(alignment: .leading) {
                Capsule().fill(LinearGradient(colors: [blue.opacity(0.26), blue.opacity(0.53)], startPoint: .leading, endPoint: .trailing))
                Image(systemName: "chevron.right.2").font(.system(size: 19, weight: .bold))
                    .foregroundColor(.white.opacity(0.8)).frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 23)
                Image(systemName: s.active || s.waiting ? "stop.fill" : "power")
                    .font(.system(size: 22, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 46, height: 46).background(ink, in: Circle()).padding(3).offset(x: travel)
            }
            .contentShape(Capsule())
            .gesture(DragGesture(minimumDistance: 8).onChanged { event in
                guard event.startLocation.x <= 65 else { return }
                travel = min(limit, max(0, event.translation.width))
            }.onEnded { event in
                let trigger = event.startLocation.x <= 65 && event.translation.width >= limit * 0.76
                withAnimation(.easeOut(duration: 0.18)) { travel = 0 }
                if trigger { model.send(.power) }
            })
            .accessibilityElement(children: .ignore).accessibilityLabel(powerLabel)
            .accessibilityAddTraits(.isButton).accessibilityAction { model.send(.power) }
        }.frame(height: 52)
    }
    private func hero(_ width: CGFloat) -> some View {
        let size = min(278, width * 0.69)
        return VStack(spacing: 0) {
            Color.clear.frame(height: size * 0.71)
            VStack(spacing: 10) {
                HStack(spacing: 23) {
                    VStack(spacing: 8) { slider; Text(powerLabel) }
                    Button { model.send(.audio) } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "speaker.wave.2").font(.system(size: 21))
                                .frame(width: 52, height: 52).overlay(Circle().stroke(ink.opacity(0.27), lineWidth: 1.5))
                            Text("声音设置").fixedSize()
                        }
                    }
                }.font(.system(size: 14))
                if !s.message.isEmpty {
                    Button { model.send(.log) } label: {
                        Text(s.message).font(.system(size: 12)).lineLimit(2).multilineTextAlignment(.center).opacity(0.78)
                    }
                }
            }.padding(.top, size * 0.29 + 12).padding(.horizontal, 24).padding(.bottom, 15).background(panel())
        }.overlay(alignment: .top) {
            ZStack(alignment: .bottom) {
                Ellipse().fill(ink.opacity(0.23)).frame(width: size * 0.77, height: 18)
                    .blur(radius: 8).rotationEffect(.degrees(-13)).offset(y: -22)
                Image("HondaScooter").resizable().scaledToFit().frame(width: size, height: size)
                    .shadow(color: ink.opacity(0.15), radius: 4, y: 6)
            }.allowsHitTesting(false)
        }
    }
    private func shortcut(_ symbol: String, _ title: String, _ action: HondaHomeModel.Action) -> some View {
        Button { model.send(action) } label: {
            VStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 22)).foregroundColor(.white)
                    .frame(width: 43, height: 43).background(ink, in: RoundedRectangle(cornerRadius: 13))
                Text(title).font(.system(size: 13)).lineLimit(1).minimumScaleFactor(0.8)
            }.frame(maxWidth: .infinity)
        }
    }
    private func tab(_ symbol: String, _ name: String, _ action: HondaHomeModel.Action?) -> some View {
        Button { if let action { model.send(action) } } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 21))
                Text(name).font(.system(size: 13))
            }.frame(maxWidth: .infinity).foregroundColor(action == nil ? blue : ink)
        }.disabled(action == nil)
    }
    var body: some View {
        GeometryReader { geo in
            let width = min(460, max(260, geo.size.width - 32))
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 13) {
                        header
                        hero(width)
                        HStack(spacing: 0) {
                            shortcut("slider.horizontal.3", "车辆信息", .status)
                            shortcut("airplayvideo", "投屏设置", .output)
                            shortcut("waveform.path.ecg", "连接日志", .log)
                            shortcut(s.keep ? "checkmark.shield.fill" : "shield", "后台保活", .keep)
                        }.padding(.vertical, 19).padding(.horizontal, 5).background(panel())
                        Button { model.send(.status) } label: {
                            HStack {
                                Image(systemName: "mappin.and.ellipse").font(.title3)
                                Text("停车位置").font(.system(size: 16, weight: .semibold))
                                Spacer()
                                Text("未接入").font(.system(size: 13)).opacity(0.75)
                                Image(systemName: "chevron.right").font(.caption)
                            }.padding(19).background(panel())
                        }
                    }.frame(width: width).padding(.vertical, 14).frame(maxWidth: .infinity)
                }
                HStack { tab("house.fill", "首页", nil); tab("airplayvideo", "投屏", .display); tab("gearshape", "设置", .settings) }
                    .padding(.vertical, 9).background(Color.white.ignoresSafeArea(edges: .bottom))
            }.foregroundColor(ink).buttonStyle(.plain)
            .background(LinearGradient(colors: [Color(red: 0.69, green: 0.77, blue: 0.93), Color(red: 0.80, green: 0.91, blue: 0.99), Color(red: 0.54, green: 0.64, blue: 0.83)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea())
        }
    }
}
