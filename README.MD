<p align="center">
  <a href="https://www.powershellgallery.com/packages/O365Synchronizer"><img src="https://img.shields.io/powershellgallery/v/O365Synchronizer.svg"></a>
  <a href="https://www.powershellgallery.com/packages/O365Synchronizer"><img src="https://img.shields.io/powershellgallery/v/O365Synchronizer.svg?label=powershell%20gallery%20preview&colorB=yellow&include_prereleases"></a>
  <a href="https://github.com/EvotecIT/O365Synchronizer"><img src="https://img.shields.io/github/license/EvotecIT/O365Synchronizer.svg"></a>
</p>

<p align="center">
  <a href="https://www.powershellgallery.com/packages/O365Synchronizer"><img src="https://img.shields.io/powershellgallery/p/O365Synchronizer.svg"></a>
  <a href="https://github.com/EvotecIT/O365Synchronizer"><img src="https://img.shields.io/github/languages/top/evotecit/O365Synchronizer.svg"></a>
  <a href="https://github.com/EvotecIT/O365Synchronizer"><img src="https://img.shields.io/github/languages/code-size/evotecit/O365Synchronizer.svg"></a>
  <a href="https://www.powershellgallery.com/packages/O365Synchronizer"><img src="https://img.shields.io/powershellgallery/dt/O365Synchronizer.svg"></a>
</p>

<p align="center">
  <a href="https://twitter.com/PrzemyslawKlys"><img src="https://img.shields.io/twitter/follow/PrzemyslawKlys.svg?label=Twitter%20%40PrzemyslawKlys&style=social"></a>
  <a href="https://evotec.xyz/hub"><img src="https://img.shields.io/badge/Blog-evotec.xyz-2A6496.svg"></a>
  <a href="https://www.linkedin.com/in/pklys"><img src="https://img.shields.io/badge/LinkedIn-pklys-0077B5.svg?logo=LinkedIn"></a>
</p>

**O365Synchronizer** is a PowerShell module that allows you to synchronize users/contacts to user mailboxes contact list. It can also be used to synchronize users between tenants as contacts or guests.

## Logging in automation

The synchronization and cleanup commands keep colored host output by default.
Select a message stream for unattended execution. Azure Automation runbooks can
use Output without enabling verbose job logging:

```powershell
Sync-O365PersonalContact -UserId 'user@contoso.com' -LogStream Output -WhatIf
Sync-O365Contact -SourceObjects $UsersToSync -LogStream Output -WhatIf
Clear-O365PersonalContact -Identity 'user@contoso.com' -LogStream Output -WhatIf
```

Output requires PSWriteColor 1.0.7 or later. It emits plain log strings, including
messages from nested helpers, on the public command's success stream. Internal
contact dictionaries, folder metadata, and synchronization results remain intact.
With `-PassThru`, the pipeline contains both log strings and action objects. To
keep action objects in a variable while displaying logs in runbook job output:

```powershell
$Actions = [System.Collections.Generic.List[object]]::new()
Sync-O365PersonalContact -UserId 'user@contoso.com' -LogStream Output -PassThru |
    ForEach-Object {
        if ($_ -is [string]) { Write-Output $_ } else { $Actions.Add($_) }
    }
```

When retaining output logs is the goal, invoke the command directly. Assigning its
output to a variable or piping it to `Out-Null` captures or discards those logs.
For other hosts, `-LogStream Verbose -Verbose` and
`-LogStream Information -InformationAction Continue` keep logs off the success stream. Azure Automation
requires verbose job logging for Verbose and does not support Information.
Stream selection applies only to this invocation; subsequent calls retain their
normal settings.

## Log retention

`Sync-O365Contact` writes messages to `-LogPath`. To prune older logs, set both
`-LogMaximum` and an explicit `-LogFilePattern`, such as `O365Sync*.log` for
`O365Sync.log` and dated archives named `O365Sync-2026-10-01.log`.
The pattern must match the active log filename and applies only to files in that
directory. Choose a pattern unique to this job; files matching a broad pattern
are eligible for deletion even if another application created them.

The limit includes the active log, which is always preserved. The newest matching
archives fill the remaining slots. Directories and links are excluded, and
`-WhatIf` prevents pruning. A zero limit disables pruning. A positive limit without
a pattern logs a warning and leaves all files in place; existing configurations
must add a pattern to enable retention.

## Features & ToDo

- 🚫 Synchronize Users between tenants as Guests
- ✅ Synchronize Users between tenants as Contacts (organization contacts)
  - ✅ Add
  - ✅ Update
  - ✅ Remove
- ✅ Synchronize GAL (Users & Contacts) to user mailbox (personal contacts)
  - ✅ Add
  - ✅ Update
  - ✅ Remove
  - ✅ Ability to synchronize only specific users (filtering)
  - ✅ Ability to synchronize only specific users (group membership)
  - ✅ Ability to synchronize to specific folder
- 🚫 Backup current contacts
- ✅ Remove current personal contacts
  - ✅ Remove current personal contacts (all)
  - ✅ Remove current personal "synchronized" contacts
  - ✅ Remove current personal "synchronized" contacts from specific folder
  - ✅ Remove current personal "synchronized" contacts from specific folder and remove the folder itself

## Installing/Updating

### For using as a module

Installation doesn't require administrative rights. You can install it using following:

```powershell
Install-Module O365Synchronizer
```

But if you don't have administrative rights on your machine:

```powershell
Install-Module O365Synchronizer -Scope CurrentUser
```

To update

```powershell
Update-Module -Name O365Synchronizer
```

That's it. Whenever there's a new version you simply run the command and you can enjoy it.
Remember, that you may need to close, reopen the PowerShell session if you have already used the module before updating it.
**The important thing** is if something works for you on production, keep using it till you test the new version on a test computer.
I do changes that may not be big, but big enough that auto-update will break your code.
For example, small rename to a parameter and your code stops working! Be responsible!

### For development purposes

If you want to contribute to the module, you can clone the repository and use it as a module, but you will need those to be installed:

```powershell
$Modules = @(
    'PSSharedGoods'
    'PSWriteColor'
)
$ModulesGraph = @(
    'Microsoft.Graph.Identity.SignIns'
    'Microsoft.Graph.Identity.DirectoryManagement'
    'Microsoft.Graph.Users'
    'Microsoft.Graph.PersonalContacts'
    'Microsoft.Graph.Authentication'
)
foreach ($Module in $Modules) {
    Install-Module -Name $Module -Force -Scope CurrentUser -Verbose
}

# Graph modules, which can be used with prerlease versions
foreach ($Module in $ModulesGraph) {
    Install-Module -Name $Module -Force -Scope CurrentUser -AllowPrerelease -Verbose
}
```

## Usage

### Synchronize GAL to user mailbox

#### Permissions required

Before being able to synchronize GAL to users contact list you need to create application in O365 with following permissions:

- `User.Read.All` - to read users
- `OrgContact.Read.All` - to read contacts
- `Contacts.ReadWrite` - to write contacts

#### Example

```powershell
Import-Module O365Synchronizer

$ClientID = '9e1b3'
$TenantID = 'ceb371'
$ClientSecret = 'nQF8'

$Credentials = [pscredential]::new($ClientID, (ConvertTo-SecureString $ClientSecret -AsPlainText -Force))
Connect-MgGraph -ClientSecretCredential $Credentials -TenantId $TenantID -NoWelcome

# Synchronization per user or multiple users in one
Sync-O365PersonalContact -UserId 'przemyslaw.klys@test.pl', 'adam.klys@test.pl' -Verbose -MemberTypes 'Contact', 'Member' -GuidPrefix 'O365Synchronizer' | Format-Table *

# preserve the older behavior that uses the Exchange mail alias as Nickname
Sync-O365PersonalContact -UserId 'przemyslaw.klys@test.pl' -NicknameSource MailNickname -Verbose

# tag synchronized contacts with categories
Sync-O365PersonalContact -UserId 'przemyslaw.klys@test.pl' -MemberTypes 'Member' -Category 'Friends', 'Work' -Verbose

# clear categories assigned by sync
Sync-O365PersonalContact -UserId 'przemyslaw.klys@test.pl' -MemberTypes 'Member' -Category @() -Verbose
```

Synchronized contacts use the GAL display name for the Outlook `Nickname` field by default. Existing managed contacts are corrected during their next sync. Use `-NicknameSource MailNickname` only when the Exchange mail alias is the intended visible nickname.

#### Choose the contact fields to synchronize

Use `-SyncField` to manage a specific set of fields:

```powershell
Sync-O365PersonalContact -UserId 'user@contoso.com' `
    -SyncField DisplayName,MobilePhone,BusinessPhones,JobTitle,Manager,Mail -WhatIf -PassThru
```

The default is `All`. Choose `All` on its own, or select one or more of
`DisplayName`, `GivenName`, `Surname`, `Nickname`, `Mail`, `MobilePhone`,
`HomePhone`, `BusinessPhones`, `CompanyName`, `Department`, `JobTitle`, `Manager`,
`BusinessAddress` and `Categories`. `BusinessAddress` manages the complete
business address. Unselected fields on existing contacts are preserved and are
omitted from new contacts. The `FileAs` source marker remains automatic.

`-Filter` controls which directory people are synchronized; it does not select
the fields written to a contact. Filtered source reads also retrieve managers.
Failed or unreadable manager reads stop synchronization before contact writes.

#### Duplicate values and contact cards

Synchronization trims phone/email arrays and removes exact repeated values.
Different phone-number formats remain distinct. Use
`-RemoveDuplicateContacts` to remove additional managed cards with the same
source identity within the selected folder:

```powershell
Sync-O365PersonalContact -UserId 'user@contoso.com' -GuidPrefix 'CompanyDirectory' `
    -RemoveDuplicateContacts -WhatIf -PassThru
```

Review the preview before removing `-WhatIf`. This does not merge personal
contacts by display name or email, and contacts outside the configured marker
prefix are excluded from cleanup.

#### Copy directory profile photos

Use `-SyncPhotos` to copy Entra user photos to managed personal contacts in the
default Contacts folder or the folder selected by `-FolderName`. It runs
independently of `-SyncField` and leaves the existing contact photo in place if the
source user has no photo. Photo changes and failures appear as separate actions
with `-PassThru`. The same sync command can retry a failed photo upload.

```powershell
Sync-O365PersonalContact -UserId 'user@contoso.com' -SyncPhotos -WhatIf -PassThru
```

For app-only access, the source photo requires `ProfilePhoto.Read.All` or
`User.Read.All`. Writing the mailbox contact photo requires `Contacts.ReadWrite`.
Outlook and the phone's native contacts app determine whether a synced mailbox
photo appears for incoming calls. Microsoft documents native contact photo sync
for [Outlook on Android](https://learn.microsoft.com/en-us/exchange/clients-and-mobile-in-exchange-online/outlook-for-ios-and-android/outlook-for-ios-and-android-faq#q-does-outlook-for-ios-and-android-support-contact-management-functionality-what-about-integration-with-the-operating-system-features).

#### Run unattended each week

Run a synchronization script through Windows Task Scheduler or an automation
host. Use application authentication, for example a certificate available to
the account running the task:

```powershell
Import-Module O365Synchronizer
Connect-MgGraph -TenantId '<tenant-id>' -ClientId '<application-id>' `
    -CertificateThumbprint '<certificate-thumbprint>' -NoWelcome

Sync-O365PersonalContact -UserId 'user1@contoso.com','user2@contoso.com' `
    -GuidPrefix 'CompanyDirectory' `
    -SyncField DisplayName,MobilePhone,BusinessPhones,JobTitle,Manager,Mail `
    -LogStream Information -PassThru
```

Set a weekly trigger for that script. The application needs the Microsoft Graph
permissions listed above with administrator consent; local Windows administrator
rights alone do not grant access to tenant contacts. Confirm the same script with
`-WhatIf` under the scheduled-task identity before enabling writes. The module
does not create or maintain the scheduled task.

#### License requirements & external users

By default, users without assigned licenses are skipped. If you need to include all unlicensed users, use `-DoNotRequireAssignedLicenses`.
If you only want to include external users without licenses, use `-IncludeExternalUsers` with one or both values:
- `Guest` (UserType = Guest)
- `ExtUPN` (UserPrincipalName contains `#EXT#`)

```powershell
# include only external users without licenses (guests and #EXT# UPNs)
Sync-O365PersonalContact -UserId 'przemyslaw.klys@test.pl' -MemberTypes 'Member', 'Guest' -IncludeExternalUsers 'Guest', 'ExtUPN' -Verbose

```

Use Exchange Online to filter recipients hidden from address lists. Preview the
changes first because the sync can remove existing managed cards for hidden
recipients.

```powershell
# Exchange-backed hidden-address filtering requires an Exchange Online session
Connect-ExchangeOnline -UserPrincipalName 'admin@contoso.com'
Sync-O365PersonalContact -UserId 'user@contoso.com' -MemberTypes 'Member','Contact' -ExcludeHiddenFromAddressList -HiddenAddressListSource Exchange -WhatIf -PassThru
```

Graph-only scripts can select `-HiddenAddressListSource Graph` for best-effort
filtering of users. Users stay in scope when Graph omits `showInAddressList`.
Microsoft advises against relying on the property, and Graph organization
contacts do not expose it.

### Synchronize users between tenants

#### Permissions required

Source tenant:
- `User.Read.All` - to read users

Target tenant:
- `Exchange.ManageAsApp` - to read/write contacts in Exchange (remember to add application to `Exchange Recipient Administrator` role)

#### Example

To synchronize users/contacts from Source tenant to Destination tenant you can do it in following way:

```powershell
# Source Tenant
$ClientID = '9e1b3c36'
$TenantID = 'ceb371f6'
$ClientSecret = 'NDE'

$Credentials = [pscredential]::new($ClientID, (ConvertTo-SecureString $ClientSecret -AsPlainText -Force))
Connect-MgGraph -ClientSecretCredential $Credentials -TenantId $TenantID -NoWelcome

# do the filtering of any kind on UsersToSync to get the users you want to synchronize
$UsersToSync = Get-MgUser | Select-Object -First 10

# Destination tenant - you need to create application with permissions to read/write contacts in Exchange
$ClientID = 'edc4302e'
Connect-ExchangeOnline -AppId $ClientID -CertificateThumbprint '2E' -Organization 'xxxxx.onmicrosoft.com'
Sync-O365Contact -SourceObjects $UsersToSync -Domains 'evotec.pl','gmail.com' -Verbose -WhatIf
```

You can revert the order and set it up to synchronize from Destination tenant to Source tenant to have a two-way synchronization.

#### Homonyms and duplicate display names

By default, organization contact synchronization now generates a unique internal Exchange `Name` for each contact, which avoids creation failures for homonyms.

If you also want the visible `DisplayName` in Exchange/GAL to be unique, enable `-EnsureUniqueDisplayName`.
This keeps the first contact as-is and appends numeric suffixes such as `2`, `3`, and `4` for later duplicates.

```powershell
# keep visible names unique for homonyms
Sync-O365Contact -SourceObjects $UsersToSync -Domains 'evotec.pl','gmail.com' -EnsureUniqueDisplayName -Verbose -WhatIf
```

#### Filtering & Folder support

```powershell
# synchronize contacts for 1 user of two types (Member, Contact) using GUID prefix and filtering by company name
# this will only synchronize contacts that have CompanyName starting with 'Evotec' or 'Ziomek'
# this will also require contacts to be in a group by 'e7772951-4b0e-4f10-8f38-eae9b8f55962'
# this will also create a folder 'O365Sync' in user's personal contacts and put synchronized contacts there
# this will also return the results in a table
Sync-O365PersonalContact -UserId 'test@evotec.pl' -MemberTypes 'Contact', 'Member' -GuidPrefix 'O365Synchronizer' -PassThru {
    Sync-O365PersonalContactFilter -Type Include -Property 'CompanyName' -Value 'Evotec*','Ziomek*' -Operator 'like'
    Sync-O365PersonalContactFilterGroup -Type Include -GroupID 'e7772951-4b0e-4f10-8f38-eae9b8f55962'
} -FolderName 'O365Sync' | Format-Table
```

#### OData prefilter & extension attributes

```powershell
# prefilter users in Microsoft Graph before downloading all users
Sync-O365PersonalContact -UserId 'test@evotec.pl' -MemberTypes 'Member' -PassThru {
    Sync-O365PersonalContactFilterOData -Filter "onPremisesExtensionAttributes/extensionAttribute5 eq 'MYFILTERCRITERIA'" -ConsistencyLevel eventual -CountVariable userCount -PageSize 999
} | Format-Table

# filter locally by extension attribute after retrieval
Sync-O365PersonalContact -UserId 'test@evotec.pl' -MemberTypes 'Member' -PassThru {
    Sync-O365PersonalContactFilter -Type Include -Property 'OnPremisesExtensionAttributes.ExtensionAttribute5' -Value @('MYFILTERCRITERIA') -Operator 'Equal'
} | Format-Table
```

### Clearing personal contacts

```powershell
# this is useful to clear current user contacts (if you have some)
# this will only delete synchronized ones (based on FileAs property that has to convert to GUID)
Clear-O365PersonalContact -Identity 'testAccount@evotec.pl' -WhatIf

# folder removal requires the folder to be empty; use -All if you want to remove every contact in that folder
# this is useful to clear current user contacts (if you have some)
# this will only delete synchronized ones (based on FileAs property that has to convert to GUID, with GUID prefix)
Clear-O365PersonalContact -Identity 'testAccount@evotec.pl' -GuidPrefix 'O365Synchronizer' -WhatIf

# this will delete all contacts
Clear-O365PersonalContact -Identity 'testAccount@evotec.pl' -All -WhatIf

# this will only delete synchronized ones (based on FileAs property that has to convert to GUID, with GUID prefix) from specific folder
Clear-O365PersonalContact -Identity 'testAccount@evotec.pl' -GuidPrefix 'O365Synchronizer' -FolderName 'O365' -WhatIf

# this will only delete synchronized ones (based on FileAs property that has to convert to GUID, with GUID prefix) from specific folder, including the folder
Clear-O365PersonalContact -Identity 'testAccount@evotec.pl' -GuidPrefix 'O365Synchronizer' -FolderName 'O365Sync' -FolderRemove -WhatIf
```
