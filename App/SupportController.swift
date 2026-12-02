import UIKit

final class SupportController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private enum Contact: CaseIterable {
        case email, issues
    }

    private static let emailAddress = "eimg@fairwayweb.com"
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Support"
        view.backgroundColor = .systemGroupedBackground
        tableView.backgroundColor = .clear
        tableView.accessibilityIdentifier = "supportContacts"
        tableView.dataSource = self
        tableView.delegate = self
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        let safeArea = view.safeAreaLayoutGuide
        let fullWidth = tableView.widthAnchor.constraint(equalTo: safeArea.widthAnchor)
        fullWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            tableView.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            tableView.widthAnchor.constraint(lessThanOrEqualTo: safeArea.widthAnchor),
            tableView.widthAnchor.constraint(lessThanOrEqualToConstant: 760),
            fullWidth,
            tableView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Contact.allCases.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        let contact = Contact.allCases[indexPath.row]
        var content: UIListContentConfiguration
        let symbol: String
        switch contact {
        case .email:
            content = .subtitleCell()
            content.text = "Email Support"
            content.secondaryText = Self.emailAddress
            symbol = "envelope"
            cell.accessibilityIdentifier = "supportEmail"
        case .issues:
            content = .cell()
            content.text = "GitHub Issues"
            symbol = "arrow.up.right"
            cell.accessibilityIdentifier = "supportIssues"
            cell.accessibilityHint = "Opens GitHub."
        }
        content.textProperties.numberOfLines = 0
        content.secondaryTextProperties.numberOfLines = 0
        let configuration = UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)
        let icon = UIImageView(image: UIImage(systemName: symbol, withConfiguration: configuration))
        icon.tintColor = .secondaryLabel
        icon.isAccessibilityElement = false
        cell.accessoryView = icon
        cell.contentConfiguration = content
        cell.isAccessibilityElement = true
        cell.accessibilityLabel = content.text
        cell.accessibilityValue = content.secondaryText
        cell.accessibilityTraits.insert(.link)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch Contact.allCases[indexPath.row] {
        case .email:
            emailSupport()
        case .issues:
            if let url = URL(string: "https://github.com/eimg/mboard/issues") { UIApplication.shared.open(url) }
        }
    }

    private func emailSupport() {
        guard let url = URL(string: "mailto:" + Self.emailAddress) else { return }
        UIApplication.shared.open(url) { [weak self] opened in
            guard !opened, let self else { return }
            let alert = UIAlertController(title: "Email Support", message: Self.emailAddress, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Copy Email Address", style: .default) { _ in
                UIPasteboard.general.string = Self.emailAddress
            })
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            present(alert, animated: true)
        }
    }
}
