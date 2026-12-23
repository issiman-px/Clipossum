/// What happens with a clip after it was chosen.
enum ClipAction {
    /// Pastes when a text field has focus, otherwise only copies.
    case automatic
    case copyOnly
    case plainText
}
