import AppKit
import CoreText

/// The menu bar icon: a filled capsule with the level carved out of it, plus a bolt while charging or a plug while
/// charging is paused. A template image, so macOS tints it for light, dark and highlighted menu bars.
enum BatteryGlyph {

	private static let capsuleAlpha: CGFloat = 0.45
	private static let capsuleSize = NSSize( width: 28, height: 14 )
	/// The design's rounded number, enlarged to fill the menu bar capsule
	private static let numberFont: NSFont = {
		let base = NSFont.systemFont( ofSize: 10, weight: .heavy )
		guard let rounded = base.fontDescriptor.withDesign( .rounded ) else { return base }
		return NSFont( descriptor: rounded, size: 10 ) ?? base
	}()
	/// The rounded font is wide; stretch it vertically so the digits fill the capsule's height
	private static let textStretch: CGFloat = 1.12

	static func capsule( percent: Int, charging: Bool, showsPlug: Bool ) -> NSImage {

		let image = NSImage( size: capsuleSize, flipped: false ) { _ in

			let body = NSRect( x: 1, y: 1.5, width: 22.5, height: 11 )
			let capsule = NSBezierPath( roundedRect: body, xRadius: 3.25, yRadius: 3.25 )
			NSColor.black.withAlphaComponent( capsuleAlpha ).setFill()
			capsule.fill()

			// Charge fill, clipped to the capsule; its right edge stays straight
			let fraction = CGFloat( min( max( percent, 0 ), 100 ) ) / 100
			if fraction > 0 {
				NSGraphicsContext.saveGraphicsState()
				capsule.addClip()
				NSColor.black.setFill()
				NSRect( x: body.minX, y: body.minY, width: body.width * fraction, height: body.height ).fill()
				NSGraphicsContext.restoreGraphicsState()
			}

			// Terminal nub, same translucent tint
			let nub = NSBezierPath( roundedRect: NSRect( x: body.maxX + 1, y: 5, width: 1.5, height: 4 ), xRadius: 0.75, yRadius: 0.75 )
			NSColor.black.withAlphaComponent( capsuleAlpha ).setFill()
			nub.fill()

			// Carve them through the fill and the capsule, so they show the menu bar background as one color
			NSGraphicsContext.saveGraphicsState()
			capsule.addClip()
			NSGraphicsContext.current?.compositingOperation = .destinationOut
			drawInlinePercent( percent, charging: charging, showsPlug: showsPlug, in: body )
			NSGraphicsContext.restoreGraphicsState()
			return true
		}
		image.isTemplate = true
		return image
	}

	/// Center the number and optional mark together by the glyph ink.
	private static func drawInlinePercent( _ percent: Int, charging: Bool, showsPlug: Bool, in body: NSRect ) {
		let string = NSAttributedString( string: "\( min( max( percent, 0 ), 100 ) )", attributes: [ .font: numberFont, .foregroundColor: NSColor.black, .kern: -0.25 ] )
		let line = CTLineCreateWithAttributedString( string )
		let ink = CTLineGetBoundsWithOptions( line, .useGlyphPathBounds )
		let markWidth: CGFloat = 5.2
		let gap: CGFloat = 0.8
		var textCenter = body.midX
		if charging || showsPlug {
			let start = body.midX - ( markWidth + gap + ink.width ) / 2
			drawMark( charging: charging, in: NSRect( x: start, y: body.midY - 4.4, width: markWidth, height: 8.8 ) )
			textCenter += ( markWidth + gap ) / 2
		}
		drawText( line, ink: ink, centerX: textCenter, centerY: body.midY )
	}

	/// Draws the line by its glyph ink, so the digits sit centered both ways.
	private static func drawText( _ line: CTLine, ink: CGRect, centerX: CGFloat, centerY: CGFloat ) {
		guard let context = NSGraphicsContext.current?.cgContext else { return }
		context.saveGState()
		context.translateBy( x: centerX, y: centerY )
		context.scaleBy( x: 1, y: textStretch )
		context.textMatrix = .identity
		context.textPosition = CGPoint( x: -ink.midX, y: -ink.midY )
		CTLineDraw( line, context )
		context.restoreGState()
	}

	/// A rounder bolt than the SF Symbol while charging; a small vertical plug while charging is held off.
	private static func drawMark( charging: Bool, in rect: NSRect ) {

		NSColor.black.setFill()
		guard let context = NSGraphicsContext.current?.cgContext else { return }
		context.saveGState()
		context.translateBy( x: rect.minX, y: rect.maxY )
		if charging {
			context.scaleBy( x: rect.width / boltBox.width, y: -rect.height / boltBox.height )
			context.translateBy( x: -boltBox.minX, y: -boltBox.minY )
			bolt().fill()
		} else {
			context.scaleBy( x: rect.width / plugBox.width, y: -rect.height / plugBox.height )
			context.translateBy( x: -plugBox.minX, y: -plugBox.minY )
			plug().forEach { $0.fill() }
		}
		context.restoreGState()
	}

	/// The bolt path's box in its own coordinates
	private static let boltBox = NSRect( x: 1.1, y: 0.6, width: 8.7, height: 12.99 )
	/// The plug's box: two prongs, body and tail
	private static let plugBox = NSRect( x: 18, y: 16, width: 26, height: 40 )

	private static func plug() -> [ NSBezierPath ] {
		let body = NSBezierPath()
		body.move( to: NSPoint( x: 18, y: 29 ) )
		body.curve( to: NSPoint( x: 21, y: 26 ), controlPoint1: NSPoint( x: 18, y: 27.34 ), controlPoint2: NSPoint( x: 19.34, y: 26 ) )
		body.line( to: NSPoint( x: 41, y: 26 ) )
		body.curve( to: NSPoint( x: 44, y: 29 ), controlPoint1: NSPoint( x: 42.66, y: 26 ), controlPoint2: NSPoint( x: 44, y: 27.34 ) )
		body.line( to: NSPoint( x: 44, y: 36 ) )
		body.curve( to: NSPoint( x: 34, y: 46 ), controlPoint1: NSPoint( x: 44, y: 41.52 ), controlPoint2: NSPoint( x: 39.52, y: 46 ) )
		body.line( to: NSPoint( x: 28, y: 46 ) )
		body.curve( to: NSPoint( x: 18, y: 36 ), controlPoint1: NSPoint( x: 22.48, y: 46 ), controlPoint2: NSPoint( x: 18, y: 41.52 ) )
		body.close()

		return [
			NSBezierPath( roundedRect: NSRect( x: 22, y: 16, width: 5.5, height: 12 ), xRadius: 2.75, yRadius: 2.75 ),
			NSBezierPath( roundedRect: NSRect( x: 34.5, y: 16, width: 5.5, height: 12 ), xRadius: 2.75, yRadius: 2.75 ),
			body,
			NSBezierPath( roundedRect: NSRect( x: 28.5, y: 44, width: 5, height: 12 ), xRadius: 2.5, yRadius: 2.5 ),
		]
	}

	private static func bolt() -> NSBezierPath {
		let path = NSBezierPath()
		path.move( to: NSPoint( x: 5.8, y: 0.6 ) )
		path.line( to: NSPoint( x: 1.1, y: 7.3 ) )
		path.curve( to: NSPoint( x: 1.54, y: 8.15 ), controlPoint1: NSPoint( x: 0.85, y: 7.66 ), controlPoint2: NSPoint( x: 1.1, y: 8.15 ) )
		path.line( to: NSPoint( x: 4.8, y: 8.15 ) )
		path.line( to: NSPoint( x: 4.05, y: 13.25 ) )
		path.curve( to: NSPoint( x: 4.86, y: 13.59 ), controlPoint1: NSPoint( x: 3.98, y: 13.72 ), controlPoint2: NSPoint( x: 4.58, y: 13.98 ) )
		path.line( to: NSPoint( x: 9.55, y: 6.85 ) )
		path.curve( to: NSPoint( x: 9.11, y: 6.0 ), controlPoint1: NSPoint( x: 9.8, y: 6.49 ), controlPoint2: NSPoint( x: 9.55, y: 6.0 ) )
		path.line( to: NSPoint( x: 5.85, y: 6.0 ) )
		path.line( to: NSPoint( x: 6.6, y: 0.9 ) )
		path.curve( to: NSPoint( x: 5.8, y: 0.6 ), controlPoint1: NSPoint( x: 6.67, y: 0.43 ), controlPoint2: NSPoint( x: 6.07, y: 0.17 ) )
		path.close()
		return path
	}
}
