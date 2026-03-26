import UIKit

class HomeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    @IBOutlet weak var activityTableView: UITableView!
    
    let activities = ["Completed Task A", "Updated Project B", "Added Comment on C", "Created Task D", "Closed Issue E"]
    
    override func viewDidLoad() {
        super.viewDidLoad()
        activityTableView?.dataSource = self
        activityTableView?.delegate = self
    }
    
    @IBAction func newTaskTapped(_ sender: UIButton) {
        // Create new task
    }
    
    @IBAction func reportsTapped(_ sender: UIButton) {
        // Show reports
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return activities.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ActivityCell") ?? UITableViewCell(style: .default, reuseIdentifier: "ActivityCell")
        cell.textLabel?.text = activities[indexPath.row]
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        performSegue(withIdentifier: "showDetail", sender: nil)
    }
}
