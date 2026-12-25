// The sizing code is totally broken. See https://stackoverflow.com/questions/80024490/why-is-the-pangolayout-reporting-an-incorrect-size-when-given-a-pangoattrlist
// Also, AttributedSubstring.utf8.count requires a newer version of Foundation, so this doesn't
// compile as written on macOS or with older toolchains on Linux.
// Older toolchains on Windows will never work for the same reason as WinUIBackend.
#if false
    @_spi(Backends) import SwiftCrossUI
    import CGtk
    import Gtk
    import Foundation

    extension GtkBackend: BackendFeatures.RichText {
        public func createRichTextView() -> Widget {
            return createTextView()
        }

        private static func attributes(
            for attributedString: AttributedString,
            environment: EnvironmentValues
        ) -> AttrList {
            let attributes = AttrList()

            let environmentAttributes = environment.attributes

            var index: guint = 0

            for run in attributedString.runs {
                let endIndex = index + guint(attributedString[run.range].utf8.count)
                defer { index = endIndex }

                let mergedAttributes = environmentAttributes.merging(
                    run.attributes,
                    mergePolicy: .keepNew
                )

                let foregroundColor = (mergedAttributes.foregroundColor ?? environment
                    .suggestedForegroundColor).resolve(in: environment)

                var runAttributes = [
                    Attribute(
                        foregroundRed: guint16(foregroundColor.red * Float(guint16.max)),
                        green: guint16(foregroundColor.green * Float(guint16.max)),
                        blue: guint16(foregroundColor.green * Float(guint16.max))
                    ),
                    Attribute(foregroundAlpha: guint16(
                        foregroundColor
                            .opacity * Float(guint16.max)
                    ))
                ]

                if let backgroundColor = mergedAttributes.backgroundColor {
                    let resolvedBackgroundColor = backgroundColor.resolve(in: environment)

                    runAttributes.append(contentsOf: [
                        Attribute(
                            backgroundRed: guint16(
                                resolvedBackgroundColor
                                    .red * Float(guint16.max)
                            ),
                            green: guint16(resolvedBackgroundColor.green * Float(guint16.max)),
                            blue: guint16(resolvedBackgroundColor.green * Float(guint16.max))
                        ),
                        Attribute(
                            backgroundAlpha: guint16(
                                resolvedBackgroundColor.opacity * Float(guint16.max)
                            )
                        )
                    ])
                }

                if let font = mergedAttributes.font {
                    let resolvedFont = font.resolve(in: environment.fontResolutionContext)

                    let weightNumber: PangoWeight.RawValue =
                        switch resolvedFont.weight {
                            case .ultraLight:
                                200
                            case .thin:
                                300
                            case .light:
                                400
                            case .regular:
                                500
                            case .medium:
                                600
                            case .semibold:
                                700
                            case .bold:
                                700
                            case .heavy:
                                800
                            case .black:
                                900
                        }

                    runAttributes.append(contentsOf: [
                        Attribute(fontSize: resolvedFont.pointSize),
                        Attribute(lineHeight: resolvedFont.lineHeight),
                        Attribute(weight: weightNumber)
                    ])

                    switch resolvedFont.design {
                        case .default:
                            break
                        case .monospaced:
                            runAttributes.append(Attribute(fontFamily: "monospace"))
                    }

                    if resolvedFont.isItalic {
                        runAttributes.append(Attribute(style: PANGO_STYLE_ITALIC))
                    }
                }

                var totalCharacterSpacing = 0.0
                if let kerning = mergedAttributes.kern {
                    totalCharacterSpacing += kerning
                }
                if let tracking = mergedAttributes.tracking {
                    totalCharacterSpacing += tracking
                }
                if totalCharacterSpacing != 0.0 {
                    runAttributes.append(Attribute(letterSpacing: totalCharacterSpacing))
                }

                if let baselineOffset = mergedAttributes.baselineOffset {
                    runAttributes.append(Attribute(rise: baselineOffset))
                }

                if let isStrikethrough = mergedAttributes.isStrikethrough {
                    runAttributes.append(Attribute(strikethrough: isStrikethrough))
                }

                if mergedAttributes.isUnderlined == true {
                    runAttributes.append(Attribute(underline: PANGO_UNDERLINE_SINGLE))
                }

                // TODO(bbrk24): textAlignment and link

                for attribute in runAttributes {
                    attribute.startIndex = index
                    attribute.endIndex = endIndex
                    attributes.insert(attribute)
                }
            }

            return attributes
        }

        public func size(
            of attributedText: AttributedString,
            whenDisplayedIn widget: Widget,
            proposedWidth: Int?,
            proposedHeight: Int?,
            environment: EnvironmentValues
        ) -> SIMD2<Int> {
            // TODO(bbrk24): This just doesn't work.
            let layout = gtk_widget_create_pango_layout(
                widget.widgetPointer,
                String(attributedText.characters)
            )
            defer { g_object_unref(UnsafeMutableRawPointer(layout)) }

            let attributes = Self.attributes(
                for: attributedText,
                environment: environment
            )

            pango_layout_set_attributes(layout, attributes.ptr)
            pango_layout_set_wrap(layout, PANGO_WRAP_WORD_CHAR)
            pango_layout_set_ellipsize(layout, PANGO_ELLIPSIZE_END)

            if let proposedWidth {
                pango_layout_set_width(
                    layout,
                    CInt(proposedWidth) * PANGO_SCALE
                )
            }
            if let proposedHeight {
                pango_layout_set_height(
                    layout,
                    CInt(proposedHeight) * PANGO_SCALE
                )
            }

            var rect = PangoRectangle()

            pango_layout_get_pixel_extents(layout, &rect, nil)

            return SIMD2(Int(rect.x + rect.width), Int(rect.height))
        }

        public func updateRichTextView(
            _ richTextView: Widget,
            content: AttributedString,
            environment: EnvironmentValues
        ) {
            let textView = richTextView as! CustomLabel

            textView.label = String(content.characters)
            textView.selectable = environment.isTextSelectionEnabled

            let attributes = Self.attributes(for: content, environment: environment)

            gtk_label_set_attributes(textView.opaquePointer, attributes.ptr)
        }
    }
#endif
