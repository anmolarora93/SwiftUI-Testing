import UIKit

class ProfileViewController: UIViewController {
    @IBOutlet weak var profileImageView: UIImageView!
    @IBOutlet weak var nameLabel: UILabel!
    @IBOutlet weak var emailLabel: UILabel!
    @IBOutlet weak var notificationSwitch: UISwitch!
    
    override func viewDidLoad() {
        super.viewDidLoad()
    }
    
    @IBAction func editProfileTapped(_ sender: UIButton) {
        // Edit profile
    }
    
    @IBAction func notificationToggled(_ sender: UISwitch) {
        // Toggle notifications
    }
}
