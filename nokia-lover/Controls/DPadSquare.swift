import SwiftUI

enum DPadDirection { case up, down, left, right }

struct DPadSquare: View {
    var size: CGFloat = 120
    var onUp: ()->Void
    var onDown: ()->Void
    var onLeft: ()->Void
    var onRight: ()->Void
    
    var body: some View {
        ZStack {
            // 外框
            Rectangle()
                .fill(Color.black.opacity(0.9))
                .frame(width: size, height: size)
                .overlay(
                    Rectangle().stroke(.white.opacity(0.7), lineWidth: 2)
                )
            
            // 视觉箭头（可选）
            Image(systemName: "arrow.up").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                .offset(y: -size*0.33)
            Image(systemName: "arrow.down").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                .offset(y:  size*0.33)
            Image(systemName: "arrow.left").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                .offset(x: -size*0.33)
            Image(systemName: "arrow.right").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                .offset(x:  size*0.33)
            
            // 命中区域：四条边（透明按钮）
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let thick = min(w, h) * 0.28 // 边缘厚度
                
                // 上
                Rectangle().fill(Color.clear)
                    .contentShape(Rectangle())
                    .frame(width: w, height: thick)
                    .position(x: w/2, y: thick/2)
                    .onTapGesture { onUp() }
                // 下
                Rectangle().fill(Color.clear)
                    .contentShape(Rectangle())
                    .frame(width: w, height: thick)
                    .position(x: w/2, y: h - thick/2)
                    .onTapGesture { onDown() }
                // 左
                Rectangle().fill(Color.clear)
                    .contentShape(Rectangle())
                    .frame(width: thick, height: h)
                    .position(x: thick/2, y: h/2)
                    .onTapGesture { onLeft() }
                // 右
                Rectangle().fill(Color.clear)
                    .contentShape(Rectangle())
                    .frame(width: thick, height: h)
                    .position(x: w - thick/2, y: h/2)
                    .onTapGesture { onRight() }
            }
            .frame(width: size, height: size)
        }
    }
}
