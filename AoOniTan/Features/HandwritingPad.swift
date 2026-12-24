import SwiftUI
import PencilKit
import Vision
import UIKit

/// 書き取りを指で書いて答える。
/// 書いた字を文字認識で読み、答えと同じなら正解。読めなかったときは自分で○×をつける。
struct HandwritingPad: View {
    let answer: String
    /// 正解・不正解が決まったら呼ぶ
    let onJudge: (Bool) -> Void

    @State private var drawing = PKDrawing()
    @State private var phase: Phase = .writing
    @State private var recognized: String?
    @State private var canvasSize: CGSize = .zero

    private enum Phase { case writing, checking, selfCheck }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topTrailing) {
                CanvasView(drawing: $drawing)
                    .background(
                        GeometryReader { geo in
                            Color.clear
                                .onAppear { canvasSize = geo.size }
                                .onChange(of: geo.size) { _, new in canvasSize = new }
                        }
                    )
                    .background(guide)
                    .frame(height: 190)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Ao.sky.opacity(0.4), lineWidth: 1)
                    )
                    .allowsHitTesting(phase == .writing)

                if phase == .writing && !drawing.strokes.isEmpty {
                    Button {
                        withAnimation(Motion.press) { drawing = PKDrawing() }
                    } label: {
                        Image(systemName: "eraser")
                            .font(.system(size: 15, weight: .bold))
                            .padding(10)
                            .background(Circle().fill(Ao.ice))
                    }
                    .padding(10)
                    .accessibilityLabel("書きなおす")
                }
            }

            switch phase {
            case .writing:
                Button("書けた") { check() }
                    .buttonStyle(AoPrimaryButtonStyle())
                    .disabled(drawing.strokes.isEmpty)
                    .opacity(drawing.strokes.isEmpty ? 0.5 : 1)
            case .checking:
                HStack { Spacer(); ProgressView(); Spacer() }
                    .frame(height: 52)
            case .selfCheck:
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("答え")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Ao.inkSoft)
                        Text(answer)
                            .font(.system(size: 34, weight: .heavy))
                            .foregroundStyle(Ao.deep)
                    }
                    Text("見くらべて、自分で判定してね。")
                        .font(.system(size: 13))
                        .foregroundStyle(Ao.inkSoft)
                    HStack(spacing: 12) {
                        Button {
                            onJudge(false)
                        } label: {
                            Label("ちがった", systemImage: "xmark")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 16).fill(Ao.miss.opacity(0.15)))
                                .foregroundStyle(Ao.miss)
                        }
                        Button {
                            onJudge(true)
                        } label: {
                            Label("書けてた", systemImage: "checkmark")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 16).fill(Ao.hit.opacity(0.2)))
                                .foregroundStyle(Ao.deep)
                        }
                    }
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .buttonStyle(.plain)
                }
                .transition(.opacity.combined(with: .offset(y: 8)))
            }
        }
        .animation(Motion.panel, value: phase)
    }

    /// 字の数だけ薄いマス目を出す
    private var guide: some View {
        HStack(spacing: 0) {
            ForEach(0..<max(answer.count, 1), id: \.self) { i in
                ZStack {
                    Color.white
                    Path { p in
                        p.move(to: CGPoint(x: 0.5, y: 0)); p.addLine(to: CGPoint(x: 0.5, y: 1))
                    }
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Ao.ice)
                }
                .overlay(alignment: .leading) {
                    if i > 0 { Rectangle().fill(Ao.sky.opacity(0.25)).frame(width: 1) }
                }
            }
        }
    }

    private func check() {
        phase = .checking
        let image = drawing.image(from: CGRect(origin: .zero, size: canvasSize == .zero ? CGSize(width: 320, height: 190) : canvasSize), scale: 2)
        Task {
            let text = await Self.recognize(image)
            recognized = text
            let normalized = text.filter { !$0.isWhitespace }
            if normalized == answer {
                onJudge(true)
            } else {
                phase = .selfCheck
            }
        }
    }

    /// 文字認識（日本語）
    private static func recognize(_ image: UIImage) async -> String {
        // 白い背景に黒い字にしてから読む
        let size = image.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        let flattened = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            image.draw(at: .zero)
        }
        guard let cg = flattened.cgImage else { return "" }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let best = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined() ?? ""
                continuation.resume(returning: best)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP"]
            request.usesLanguageCorrection = false
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            DispatchQueue.global(qos: .userInitiated).async {
                do { try handler.perform([request]) } catch { continuation.resume(returning: "") }
            }
        }
    }
}

/// PencilKit のキャンバス（指でも書ける）
private struct CanvasView: UIViewRepresentable {
    @Binding var drawing: PKDrawing

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: UIColor(red: 0.07, green: 0.10, blue: 0.20, alpha: 1), width: 9)
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.isScrollEnabled = false
        canvas.delegate = context.coordinator
        canvas.drawing = drawing
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        if canvas.drawing != drawing { canvas.drawing = drawing }
    }

    func makeCoordinator() -> Coordinator { Coordinator(drawing: $drawing) }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var drawing: Binding<PKDrawing>
        init(drawing: Binding<PKDrawing>) { self.drawing = drawing }
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            drawing.wrappedValue = canvasView.drawing
        }
    }
}
