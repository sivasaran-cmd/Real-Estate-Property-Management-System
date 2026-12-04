// Epic C.1: test users, roles and permission set assignments. Safe to run again.
User admin = [SELECT Id, Email FROM User WHERE Id = :UserInfo.getUserId()];
Map<String, Id> roles = new Map<String, Id>();
for (UserRole r : [SELECT Id, DeveloperName FROM UserRole]) roles.put(r.DeveloperName, r.Id);
Map<String, Id> profiles = new Map<String, Id>();
for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('Nestora Manager', 'Nestora Staff')]) profiles.put(p.Name, p.Id);

admin.UserRoleId = roles.get('Director_of_Operations');
update admin;

String suffix = UserInfo.getOrganizationId().left(15).toLowerCase();
List<Object[]> specs = new List<Object[]>{
    new Object[]{'usera', 'Test User A', 'Anitha', 'Nestora Manager', 'Property_Manager_Chennai', 'Property_Manager'},
    new Object[]{'userb', 'Test User B', 'Bharath', 'Nestora Staff', 'Leasing_Agent_Chennai', 'Leasing_Agent'},
    new Object[]{'userc', 'Test User C', 'Chitra', 'Nestora Staff', 'Maintenance_Coordinator_Chennai', 'Maintenance_Coordinator'}
};
Database.DMLOptions opts = new Database.DMLOptions();
opts.EmailHeader.triggerUserEmail = false;
List<User> users = new List<User>();
for (Object[] s : specs) {
    String uname = 'nestora.' + s[0] + '.' + suffix + '@example.com';
    List<User> found = [SELECT Id FROM User WHERE Username = :uname];
    User u = found.isEmpty() ? new User(Username = uname) : found[0];
    u.FirstName = (String) s[2];
    u.LastName = (String) s[1];
    u.Alias = ((String) s[0]).left(5);
    u.Email = admin.Email;
    u.ProfileId = profiles.get((String) s[3]);
    u.UserRoleId = roles.get((String) s[4]);
    u.TimeZoneSidKey = 'Asia/Kolkata';
    u.LocaleSidKey = 'en_IN';
    u.LanguageLocaleKey = 'en_US';
    u.EmailEncodingKey = 'UTF-8';
    u.setOptions(opts);
    users.add(u);
}
List<User> toInsert = new List<User>();
List<User> toUpdate = new List<User>();
for (User u : users) { if (u.Id == null) toInsert.add(u); else toUpdate.add(u); }
insert toInsert;
update toUpdate;

Map<String, Id> ps = new Map<String, Id>();
for (PermissionSet p : [SELECT Id, Name FROM PermissionSet WHERE Name IN ('Property_Manager', 'Leasing_Agent', 'Maintenance_Coordinator')]) ps.put(p.Name, p.Id);
Set<String> have = new Set<String>();
for (PermissionSetAssignment a : [SELECT AssigneeId, PermissionSetId FROM PermissionSetAssignment WHERE PermissionSetId IN :ps.values()]) have.add('' + a.AssigneeId + a.PermissionSetId);
List<PermissionSetAssignment> psa = new List<PermissionSetAssignment>();
for (Integer i = 0; i < users.size(); i++) {
    Id psId = ps.get((String) specs[i][5]);
    if (!have.contains('' + users[i].Id + psId)) psa.add(new PermissionSetAssignment(AssigneeId = users[i].Id, PermissionSetId = psId));
}
insert psa;

// Maintenance Team public group: the Maintenance Coordinator - Chennai role
Group team = [SELECT Id FROM Group WHERE DeveloperName = 'Maintenance_Team'];
Group roleGroup = [SELECT Id FROM Group WHERE Type = 'Role' AND RelatedId = :roles.get('Maintenance_Coordinator_Chennai')];
if ([SELECT COUNT() FROM GroupMember WHERE GroupId = :team.Id AND UserOrGroupId = :roleGroup.Id] == 0) {
    insert new GroupMember(GroupId = team.Id, UserOrGroupId = roleGroup.Id);
}
for (User u : [SELECT Name, Username, Profile.Name, UserRole.Name FROM User WHERE Id IN :users]) {
    System.debug('NESTORA ' + u.Name + ' | ' + u.Profile.Name + ' | ' + u.UserRole.Name + ' | ' + u.Username);
}
