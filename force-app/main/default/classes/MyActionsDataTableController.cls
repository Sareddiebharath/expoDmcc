/**
 * Name        : MyActionsDataTableController
 * Description : AuraEnabled controller that returns MyActions data as LWC lightning-datatable
 *               columns + records. Ported from CLS_MyActionsController (Visualforce).
 *
 * Rules applied during port:
 *  - All ActionType labels, ActnDetail messages, externalStatus values and URLs are
 *    copied character-for-character from CLS_MyActionsController with NO modifications.
 *  - getMyActions() contains ZERO SOQL. Every query lives in its own private static method.
 *  - getData() retains the original generic field-set based query unchanged.
 */
public without sharing class MyActionsDataTableController {

    // =========================================================================
    // Response wrapper
    // =========================================================================
    public class DataTableResponse {
        @AuraEnabled public List<Map<String, Object>> records    = new List<Map<String, Object>>();
        @AuraEnabled public List<Map<String, Object>> columns    = new List<Map<String, Object>>();
        @AuraEnabled public Integer                   totalCount = 0;
    }

 

    // =========================================================================
    // getMyActions  –  portal My Actions list
    // =========================================================================
    @AuraEnabled(cacheable=true)
    public static DataTableResponse getMyActions(
            String  filtervalue,
            String  sortBy,
            String  sortDirection,
            Integer rowSize,
            Integer offsetSize) {
        // Default filtervalue to 'none' (same as VF page default) if not supplied
        if (String.isBlank(filtervalue)) { filtervalue = 'none'; }

        DataTableResponse response = new DataTableResponse();
        response.columns = buildMyActionsColumns();

        String strAccId = getAccountIdForUser(UserInfo.getUserId());
        if (String.isBlank(strAccId)) { return response; }

        Date   ThisDate = System.today();
        String SRPrefix = Service_Request__c.sObjectType.getDescribe().getKeyPrefix();
        String arPrefix = Application_Request__c.sObjectType.getDescribe().getKeyPrefix();
        String CancelPage = 'PortalHome';

        MyActionsUtilcls objcs = new MyActionsUtilcls();

        // ── Configurable durations from System_Parameters__c ─────────────────
        Map<String, System_Parameters__c> systemParameters = System_Parameters__c.getAll();

        Integer estduration = getParamInt(systemParameters, 'Establishment_Card_Due_Days', 90);
        Date    Establishment_ExpDate_Config = System.Today().addDays(estduration);

        Integer cecduration = getParamInt(systemParameters, 'CEC_Due_Days', 90);
        Date    CEC_ExpDate_Config = System.Today().addDays(cecduration);

        Integer picduration = getParamInt(systemParameters, 'PIC_Due_Days', 30);
        Date    PIC_ExpDate_Config = System.Today().addDays(picduration);

        Integer leaseduration = getParamInt(systemParameters, 'Lease_Due_Days', 90);
        Date    Lease_ExpDate_Config = System.Today().addDays(leaseduration);

        Integer licduration = getParamInt(systemParameters, 'License_Due_Days', 90);
        Date    License_ExpDate_Config = System.Today().addDays(licduration);

        // V1.39
        Integer insuranceDuration = getParamInt(systemParameters, 'Insurance_Due_Days', 30);
        Date    insurnaceExpDateConfig = System.Today().addDays(insuranceDuration);

        //1.7 -start
        Integer kprenewalDuration = getParamInt(systemParameters, 'KP_Renewal_Due_Days', 90);
        Date    KP_Renewal_ExpDate_Config = System.Today().addDays(kprenewalDuration);
        //1.7 -End

        //1.16
        Integer coffeerenewalDuration = getParamInt(systemParameters, 'CoffeeMember_Renewal_Due_Days', 90);
        Date    Coffee_Renewal_ExpDate_Config = System.Today().addDays(coffeerenewalDuration);

        Integer tfRenewalDuration = getParamInt(systemParameters, 'TF_Renewal_Due_Days', 90);
        Date    Tradeflow_Renewal_ExpDate_Config = System.Today().addDays(tfRenewalDuration);

        Date threeMonthFrmNow = System.today().addMonths(3);
        Date dueDate          = System.today().addDays(7);

        // ── Pre-built maps (no SOQL here – delegated to query methods) ────────
        Map<String, List<Service_Request__c>>     MapSubmittedSRs = queryMapSubmittedSRs(strAccId);
        Map<String, List<Application_Request__c>> MapSubmittedARs = queryMapSubmittedARs(strAccId);
        List<Service_Request__c>                  lstDraftSRs     = queryDraftKYCSRs(strAccId);

        // ── All data sets via dedicated query methods ─────────────────────────
        List<Step__c>             stepsList             = querySteps(strAccId);
        List<License__c>          licList               = queryLicenses(strAccId, ThisDate, License_ExpDate_Config);
        List<License_Permit__c>   licensePermitList     = queryLicensePermits(strAccId, insurnaceExpDateConfig);
        List<Lease__c>            leaseList             = queryLeases(strAccId, ThisDate, Lease_ExpDate_Config);
        List<Document_Details__c> cecList               = queryCECDocuments(strAccId, ThisDate, CEC_ExpDate_Config);
        List<Document_Details__c> picList               = queryPICDocuments(strAccId, ThisDate, PIC_ExpDate_Config);
        List<Document_Details__c> estList               = queryEstablishmentCards(strAccId, ThisDate, Establishment_ExpDate_Config);
        List<Document_Details__c> expiredHealthDocsList = queryHealthInsuranceDocs(strAccId, threeMonthFrmNow);
        List<Account>             accList               = queryAccount(strAccId);
        List<Membership_Detail__c> membershipDetailsList    = queryKPCoffeeMemberships(strAccId, ThisDate, KP_Renewal_ExpDate_Config);
        List<Membership_Detail__c> TFmembershipDetailsList  = queryTFMemberships(strAccId, ThisDate, Tradeflow_Renewal_ExpDate_Config);
        List<Relationship__c>     relationships         = queryUBORelationships(strAccId);
        List<Service_Request__c>  requests              = queryUBOServiceRequests(strAccId);
        List<Inspection__c>       inspLst               = queryInspections(strAccId);
        List<SR_Price_Item__c>    srpList               = querySRPriceItems(strAccId, threeMonthFrmNow, dueDate);
        List<Lease__c>            leaseActionList        = queryDDSLeases(strAccId, threeMonthFrmNow, dueDate);

        // Tradeflow Application inline queries (V1.27) – also delegated
        List<Membership_Detail__c> tfMemberships = new List<Membership_Detail__c>();
        List<Application_Request__c> tfAR        = new List<Application_Request__c>();
        if (!accList.isEmpty() && accList[0].Lead_Id__r.RecordType.DeveloperName == 'Commodities') {
            Id accId = accList[0].Id;
            tfMemberships = queryTFMembershipsForApplication(accId);
            if (tfMemberships.isEmpty()) {
                tfAR = queryTFApplicationRequests(accId);
            }
        }

        // Separate remote / violation sets (same logic as original constructor)
        Set<Id>            remoteInsSet = new Set<Id>();
        Set<Inspection__c> violationSet = new Set<Inspection__c>();
        for (Inspection__c insp : inspLst) {
            if (insp.RecordType.DeveloperName == 'Remote_Inspection' &&
               (insp.Remote_Inspection_Request__c == null ||
                insp.Remote_Inspection_Request__r.External_Status_Name__c.equalsIgnoreCase('Draft'))) {
                remoteInsSet.add(insp.Id);
            }
            if (insp.RecordType.DeveloperName == 'Physical_Inspection' &&
                insp.Physical_Inspection_Request__c != null &&
                insp.Physical_Inspection_Request__r.External_Status_Name__c.equalsIgnoreCase('Draft')) {
                violationSet.add(insp);
            }
        }

        // ── Build action rows ─────────────────────────────────────────────────
        List<Map<String, Object>> rows = new List<Map<String, Object>>();

        // ── Remote Inspection + Physical Inspection (violations) ─────────────
        if (filtervalue == 'none' || filtervalue == 'Remote Inspection') {
            if (!remoteInsSet.isEmpty()) {
                for (Id insId : remoteInsSet) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting renewal.');
                    row.put('actionDetail',   'To ensure that member companies are in compliance with DMCC free zone rules and regulations, please start the remote inspection process by clicking the action link and filling the details.');
                    row.put('actionUrl',      '/RemoteInspectionPage?Id=' + insId);
                    row.put('cancelUrl',      'not applicable');
                    row.put('dueDate',        'Due Now');
                    row.put('actionType',     'Remote Inspection');
                    rows.add(row);
                }
            }
            if (!violationSet.isEmpty()) {
                for (Inspection__c insId : violationSet) {
                    Map<String, Object> row = makeRow();
                    row.put('actionDetail',   'Please respond to the violation notification.');
                    row.put('externalStatus', 'Awaiting comments on the violations imposed.');
                    row.put('actionUrl',      '/ViolationPage?Id=' + insId.Id + '&stepId=' + insId.Physical_Inspection_Request__c);
                    row.put('srNumber',       insId.Physical_Inspection_Request__r.Name);
                    row.put('cancelUrl',      'not applicable');
                    row.put('dueDate',        'Due Now');
                    row.put('actionType',     'Physical Inspection');
                    rows.add(row);
                }
            }
        }

        // ── Ultimate Beneficial Owner (v1.26) ────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Ultimate Beneficial Owner') {
            if (relationships.isEmpty() == false && requests.isEmpty()) {
                String declareUBORecId = Service_Request__c.SobjectType.getDescribe()
                    .getRecordTypeInfosByDeveloperName()
                    .get('X291_Declare_Ultimate_Beneficial_Owner').getRecordTypeId();
                if (MapSubmittedSRs.containsKey('X291_Declare_Ultimate_Beneficial_Owner') == false) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting update');
                    row.put('actionType',     'Declare Ultimate Beneficial Owner');
                    row.put('renewUrl',       '/' + SRPrefix + '/e?RecordType=' + declareUBORecId);
                    row.put('recordTypeId',   declareUBORecId);
                    row.put('cancelUrl',      'not applicable');
                    row.put('actionDetail',   'As per UAE Federal regulation, the member companies required to update UBO details for their corporate shareholder / parent company.');
                    row.put('dueDate',        'Due Now');
                    rows.add(row);
                }
            }
        }

        // ── DDS Mandate ───────────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'DDS Mandate') {
            if (!srpList.isEmpty()) {
                for (SR_Price_Item__c srp : srpList) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting Registeration');
                    row.put('actionType',     'DDS Payment Option');
                    row.put('renewUrl',       '/apex/DDSDetailPage?srpId=' + srp.Id);
                    row.put('cancelUrl',      'not applicable');
                    row.put('reviewUrl',      srp.Id);
                    row.put('actionDetail',   'DDS Register for Package Subscription - ' + srp.Name);
                    row.put('dueDate',        'Due Now');
                    rows.add(row);
                }
            }
            if (!leaseActionList.isEmpty()) {
                for (Lease__c lease : leaseActionList) {
                    if (!lease.Lease_Payment_Terms1__r.isEmpty()) {
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting Registeration');
                        row.put('actionType',     'DDS Payment Option');
                        row.put('renewUrl',       '/apex/DDSDetailPage?leaseId=' + lease.Id);
                        row.put('cancelUrl',      'not applicable');
                        row.put('reviewUrl',      lease.Id);
                        row.put('actionDetail',   lease.Lease_Number__c + ' - DDS Register for Rent or Service Charge Payment');
                        row.put('dueDate',        'Due Now');
                        rows.add(row);
                    }
                }
            }
        }

        // ── Pending Step ──────────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Pending Step') {
            system.debug('stepsList'+stepsList);
            for (Step__c stp : stepsList) {
                if (stp.SR__r.RecordType.DeveloperName != 'X450_Economic_Substance_Notification') { //1.34 added filter for ESR
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting more info or documents re-upload.');
                    row.put('stp',            stp);

                    if (stp.SR__c != null) { //v1.28
                        row.put('recordId', stp.SR__c);
                        row.put('srNumber', stp.SR__r.Name);

                        SR_Template__c     srTempalte = new SR_Template__c();
                        Service_Request__c stepSR     = new Service_Request__c();
                        stepSR.Id                     = stp.SR__c;
                        stepSR.RecordTypeId           = stp.SR__r.RecordTypeId;
                        stepSR.finalizeAmendmentFlg__c = stp.SR__r.finalizeAmendmentFlg__c;
                        stepSR.SR_Template__r          = srTempalte;
                        srTempalte.SR_RecordType_API_Name__c = stp.SR__r.RecordType.DeveloperName;

                    //    row.put('customUrl', CLS_ServicesController.getEditLightningURL(stp.SR__c, stp.SR__r.Name, 'service-request', stepSR));
                        if ((stp.SR__r.RecordType.DeveloperName == 'Compliance_Approval' ||
                             stp.SR__r.RecordType.DeveloperName == 'State_Security_Approval') &&
                             stp.SR__r.Parent_SR__c != null &&
                             Constants.LIGHTNING_PARENT_SR_RT.contains(stp.SR__r.Parent_SR__r.Record_Type_Name__c)) {
                            row.put('customUrl', Label.NewLEXSwithURL + '/services-steps?id=' + stp.Parent_SR__c); //V1.45
                        }
                        row.put('isLightningService', stp.SR__r.SR_Template__r.LightningService__c); // v1.36

                        if (stp.SR__r.SR_Template__r.LightningService__c ||
                           (stp.SR__r.Current_Company_Type__c == 'Freelance' &&
                           (stp.SR__r.RecordType.DeveloperName == 'Renew_An_Employee_Residence_Permit_Visa' ||
                            stp.SR__r.RecordType.DeveloperName == 'New_Employment_Visa_V3'))) { //1.40
                            //V1.47 Start
                            String srType = (stp.Parent_SR__c != null) ? stp.Parent_SR_Type__c : stp.SR_Type_Step__c;
                            if (stp.SR__r.SR_Template__r.LightningService__c &&
                               (srType == 'New_Employment_Visa_Split_Price_V3' ||
                                srType == 'Employment card (employee on father/husband sponsorship)' ||
                                srType == 'Employment card renewal (employee on father/husband sponsorship)')) {
                                Date lightningDate   = stp.SR__r.SR_Template__r.Lightning_Migrated_Date__c;
                                Date srSubmittedDate = stp.SR__r.Submitted_Date__c;
                                if (srSubmittedDate != null && lightningDate != null && srSubmittedDate < lightningDate) {
                                    row.put('reviewUrl', '/' + stp.Id + '?cancelURL=' + CancelPage);
                                    Id srId = stp.Parent_SR__c != null ? stp.Parent_SR__c : stp.SR__c;
                                    row.put('customUrl', '/' + srId + '?cancelURL=' + CancelPage);
                                } else {
                                    Id srId = stp.Parent_SR__c != null ? stp.Parent_SR__c : stp.SR__c;
                                    row.put('reviewUrl', Label.NewLEXSwithURL + '/service-request/' + srId);
                                }
                            }
                            //V1.47 End
                            else {
                                row.put('reviewUrl', CLS_ServicesController.getEditLightningURL(stp.Id, stp.Name, 'step', stepSR)); //V1.45
                            }
                        } else if ((stp.SR__r.RecordType.DeveloperName == 'Compliance_Approval' ||
                                    stp.SR__r.RecordType.DeveloperName == 'State_Security_Approval') &&
                                    stp.SR__r.Parent_SR__c != null &&
                                    Constants.LIGHTNING_PARENT_SR_RT.contains(stp.SR__r.Parent_SR__r.Record_Type_Name__c)) {
                            row.put('reviewUrl', Label.NewLEXSwithURL + '/services-steps?id=' + stp.Parent_SR__c); //V1.45
                        } else {
                            row.put('reviewUrl', '/' + stp.Id + '?cancelURL=' + CancelPage);
                        }

                    } else if (stp.Application_Request__c != null) { //v1.28
                        row.put('recordId',          stp.Application_Request__c);
                        row.put('srNumber',          stp.Application_Request__r.Name);
                        row.put('isLightningService', false); // v1.36
                        row.put('reviewUrl',         '/' + stp.Id + '?cancelURL=' + CancelPage);
                    }

                    row.put('actionType', 'Pending Step');

                    String PortalSRName = '';
                    if (stp.SR__c != null && stp.SR__r.SR_Template__c != null &&
                        stp.SR__r.SR_Template__r.Portal_Service_Request_Name__c != null) {
                        PortalSRName = stp.SR__r.SR_Template__r.Portal_Service_Request_Name__c;
                    }
                    if (PortalSRName != '') {
                        row.put('actionDetail', stp.Step_Name__c + ' - ' + PortalSRName);
                    } else {
                        row.put('actionDetail', stp.Step_Name__c);
                    }
                    row.put('dueDate', 'Due Now');

                    if (stp.Owner.Name == 'MSA Counter Submissions') {
                        row.put('actionDetail', 'Pending submission of original documents - ' + (PortalSRName != '' ? PortalSRName : stp.Step_Name__c));
                        row.put('reviewUrl',    'Visit DMCC Counter');
                    }

                    if (stp.SR_Record_Type__c == 'New_Company_Application_L2L') { // 1.32
                        row.put('actionDetail', stp.Step_Name__c + ' - ' + PortalSRName);
                        row.put('reviewUrl',    'Back to NCA Process');
                    }

                    if (stp.Owner.Name.indexOf('Client') > -1 && stp.SR_Step__c != null &&
                        stp.SR_Step__r.Step_Template_Code__c == 'PROCESS_CUSTOMER_SIGNATURE') {
                        if (stp.SR__r.RecordType.DeveloperName == 'Manage_KYC_and_E_Sign_Subscription') { //v1.8
                            row.put('actionDetail', 'Pending E-signature \u2013 ' + stp.SR__r.Contact_Name__c + ' - ' + PortalSRName);
                        } else {
                            row.put('actionDetail', 'Pending E-signature \u2013 ' + stp.SR__r.Passport_Name__c + ' - ' + PortalSRName);
                        }
                        row.put('reviewUrl', 'Awaiting E-signature');
                    }

                    if (stp.Owner.Name.indexOf('Client') > -1 && stp.SR_Step__c != null &&
                       (stp.SR_Step__r.Step_Template_Code__c == 'AWAITING_COMMENTS_ON_VIOLATIONS' ||
                        stp.SR_Step__r.Step_Template_Code__c == 'ADDITIONAL_COMMENTS_ON_VIOLATIONS')) { //V1.28
                        if (String.isNotBlank(stp.Application_Request__r.Related_Inspection_Id__c)) {
                            row.put('externalStatus', 'Awaiting comments on the violations imposed.');
                            row.put('reviewUrl',      '/ViolationPage?Id=' + stp.Application_Request__r.Related_Inspection_Id__c + '&stepId=' + stp.Id);
                        } else {
                            continue;
                        }
                    }

                    if (stp.Owner.Name.indexOf('Client') > -1 && stp.SR_Step__c != null &&
                        stp.SR_Step__r.Step_Template_Code__c == 'DDS_CANCELLATION' &&
                        stp.Summary__c == 'DDS Cancellation by Customer') {
                        row.put('reviewUrl',    '/apex/DDSDetailPage?cancelDDS=' + stp.SR__c);
                        row.put('actionDetail', 'DDS Cancellation for Lease - ' + stp.SR__r.Lease__r.Lease_Number__c);
                    }

                    if (stp.Owner.Name.indexOf('Client') > -1 && stp.SR_Step__c != null &&
                        stp.SR_Step__r.Step_Template_Code__c == 'APPROVE_REQUEST' &&
                        stp.Summary__c == 'DDS Registration by Customer') {
                        row.put('reviewUrl',    '/apex/DDSDetailPage?srpId=' + stp.SR__r.Lease__c);
                        row.put('actionDetail', 'DDS Registeration for Lease - ' + stp.SR__r.Lease__r.Lease_Number__c);
                    }

                    if (stp.Owner.Name.indexOf('Client') > -1 && stp.SR_Step__c != null &&
                        stp.SR_Step__r.Step_Template_Code__c == 'NOTIFY_CUSTOMER' &&
                        stp.Summary__c == 'Re-upload DDS Document') {
                        row.put('reviewUrl',    '/apex/DDSDetailPage');
                        row.put('actionDetail', 'DDS Mandate - ' + stp.Summary__c);
                    }

                    rows.add(row);
                }
            }
        }

        // ── Lease Renewal (non-OLA) ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Lease Renewal') {
            for (Lease__c lease : leaseList) {
                if (lease.Space_Type__c != 'OLA') {
                    String  RenewalId = objcs.GetRecordTypeId('Lease-Renew');
                    Boolean SRExists  = false;
                    if (MapSubmittedSRs.get(lease.Id) != null && MapSubmittedSRs.get(lease.Id).size() > 0) {
                        for (Service_Request__c sr : MapSubmittedSRs.get(lease.Id)) {
                            if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                        }
                    }
                    if (SRExists == false || System.test.isRunningTest()) {
                        if (lease.Lease_Termination_Date__c != null) {
                            String msg = 'Expiring';
                            if (lease.Lease_Termination_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('actionType',     'Lease Renewal');
                            row.put('leaseId',        lease.Id);
                            row.put('renewUrl',       '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                            row.put('recordTypeId',   RenewalId);
                            row.put('cancelUrl',      'not applicable');
                            row.put('actionDetail',   'Company Lease ' + msg + ' on ' + lease.Lease_Termination_Date__c.format());
                            row.put('dueDate',        String.valueOf(lease.Lease_Termination_Date__c.format()));
                            rows.add(row);
                        }
                    }
                }
            }
        }

        // ── Renew Expired OLA Lease ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Renew Expired OLA Lease') {
            for (Lease__c leaseOLA : leaseList) {
                if (leaseOLA.Space_Type__c == 'OLA') {
                    String  RenewalId = objcs.GetRecordTypeId('Renew Outdoor License Agreement');
                    Boolean SRExists  = false;
                    if (MapSubmittedSRs.get(leaseOLA.Id) != null && MapSubmittedSRs.get(leaseOLA.Id).size() > 0) {
                        for (Service_Request__c sr : MapSubmittedSRs.get(leaseOLA.Id)) {
                            if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                        }
                    }
                    if (leaseOLA.parent_lease__c != null &&
                        MapSubmittedSRs.get(leaseOLA.parent_lease__c) != null &&
                        MapSubmittedSRs.get(leaseOLA.parent_lease__c).size() > 0) {
                        for (Service_Request__c sr : MapSubmittedSRs.get(leaseOLA.parent_lease__c)) {
                            if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                        }
                    }
                    if (SRExists == false || System.test.isRunningTest()) {
                        if (leaseOLA.Lease_Termination_Date__c != null) {
                            String msg = 'Expiring';
                            if (leaseOLA.Lease_Termination_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('leaseId',        leaseOLA.Id);
                            row.put('renewUrl',       '/' + SRPrefix + '/e?RecordType=' + RenewalId + '&RecId=' + leaseOLA.Id);
                            row.put('cancelUrl',      'not applicable');
                            row.put('recordTypeId',   RenewalId);
                            row.put('actionType',     'Renew Expired OLA Lease');
                            row.put('actionDetail',   leaseOLA.Lease_Number__c + '  -  ' + 'OLA Lease ' + msg + ' on ' + leaseOLA.Lease_Termination_Date__c.format());
                            row.put('dueDate',        String.valueOf(leaseOLA.Lease_Termination_Date__c.format()));
                            rows.add(row);
                        }
                    }
                }
            }
        }

        // ── Business Directory Update ─────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Business Directory Update') {
            if (accList.size() > 0 && accList[0].Business_Directory_Updated_Date__c != null) {
                Date finEndDate   = accList[0].Business_Directory_Updated_Date__c.addYears(1);
                Date pubStartDate = finEndDate.addMonths(-3);
                if (System.today() >= pubStartDate && System.today() <= finEndDate) {
                    String RenewalId = objcs.GetRecordTypeId('BusinessDirectory-Renew');
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting update.');
                    row.put('actionType',     'Business Directory Update');
                    row.put('renewUrl',       '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                    row.put('recordTypeId',   RenewalId);
                    row.put('cancelUrl',      'not applicable');
                    row.put('actionDetail',   'Business Directory Last Updated on ' + accList[0].Business_Directory_Updated_Date__c.format());
                    row.put('dueDate',        String.valueOf(finEndDate.format()));
                    rows.add(row);
                }
            }
        }

        // ── Audited Financials Submission ─────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Audited Financials Submission') {
            if (accList.size() > 0 && accList[0].Financial_End_Date__c != null) {
                Date finEndDate = accList[0].Financial_End_Date__c;
                Date FinDueDate = accList[0].Final_Submission_Date__c; // 1.22
                if (accList[0].Grace_Period_End__c != null && accList[0].Grace_Period_End__c > FinDueDate) {
                    FinDueDate = accList[0].Grace_Period_End__c; //v1.4
                }
                if (finEndDate != null && finEndDate <= System.today() && FinDueDate != null) {
                    Date   finStartDate = accList[0].MOA_Issued_Date__c;
                    String msg = '';
                    if (finStartDate != null) {
                        msg = 'Audited Financial Submissions for the period ' + accList[0].MOA_Issued_Date__c.format() + ' - ' + finEndDate.format() + ' is due on or before ' + FinDueDate.format();
                    } else {
                        msg = 'Audited Financial Submissions is due on or before ' + FinDueDate.format();
                    }
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting submission.');
                    row.put('actionType',     'Audited Financials Submission');
                    //V1.43
                    row.put('renewUrl',       Label.NewLEXSwithURL + '/submit-afs?RecordType=' +
                        Schema.SObjectType.Application_Request__c.getRecordTypeInfosByDeveloperName()
                            .get('Apply_to_submit_audited_financial_report').getRecordTypeId() +
                        '%26accountid=' + accList[0].Id);
                    row.put('cancelUrl',      'not applicable');
                    row.put('actionDetail',   msg);
                    row.put('dueDate',        String.valueOf(FinDueDate.format()));
                    rows.add(row);
                }
            }
        }

        // ── License Renewal ───────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'License Renewal') {
            for (License__c lic : licList) {
                String  RenewalId = objcs.GetRecordTypeId('License-Renew');
                String  CancelId  = objcs.GetRecordTypeId('License-Cancel');
                Boolean SRExists  = false;
                if (MapSubmittedSRs.get(lic.Id) != null && MapSubmittedSRs.get(lic.Id).size() > 0) {
                    for (Service_Request__c sr : MapSubmittedSRs.get(lic.Id)) {
                        if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                    }
                }
                if (SRExists == false || System.test.isRunningTest()) {
                    if (lic.License_Expiry_Date__c != null) {
                        String msg = 'Expiring';
                        if (lic.License_Expiry_Date__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus',  'Awaiting renewal.');
                        row.put('actionType',      'License Renewal');
                        row.put('renewUrl',        '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('recordTypeId',    RenewalId);
                        row.put('cancelRecTypeId', CancelId);
                        row.put('cancelUrl',       '/' + SRPrefix + '/e?RecordType=' + CancelId);
                        row.put('actionDetail',    'Company License ' + lic.Name + ' ' + msg + ' on ' + lic.License_Expiry_Date__c.format());
                        row.put('dueDate',         String.valueOf(lic.License_Expiry_Date__c.format()));
                        rows.add(row);
                    }
                }
            }
        }

        // ── Insurance Renewal (V1.39) ─────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Insurance Renewal') {
            for (License_Permit__c licensePermit : licensePermitList) {
                String  RenewalId = objcs.GetRecordTypeId('Insurance-Renew');
                Boolean SRExists  = false;
                if (MapSubmittedSRs.get(licensePermit.License__c) != null &&
                    MapSubmittedSRs.get(licensePermit.License__c).size() > 0) {
                    for (Service_Request__c sr : MapSubmittedSRs.get(licensePermit.License__c)) {
                        if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                    }
                }
                // V1.39
                if (SRExists == false || System.test.isRunningTest()) {
                    String msg = 'Expiring';
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting renewal.');
                    row.put('actionType',     'Insurance Renewal');
                    row.put('renewUrl',       '/InsuranceDetailsCmpVF');
                    row.put('cancelUrl',      'not applicable');
                    row.put('recordTypeId',   RenewalId);
                    row.put('actionDetail',   'Insurance for ' + licensePermit.License__r.Name + ' ' + msg + ' on ' + licensePermit.Date_To__c.format());
                    row.put('dueDate',        String.valueOf(licensePermit.Date_To__c.format()));
                    rows.add(row);
                }
            }
        }

        // ── KYC Update ────────────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'KYC Update') {
            for (Service_Request__c sr : lstDraftSRs) {
                Map<String, Object> row = makeRow();
                row.put('externalStatus', 'Awaiting KYC Update.');
                row.put('srNumber',       sr.Name);
                row.put('actionType',     'KYC Update');
                row.put('recordId',       sr.Id);
                row.put('cancelUrl',      'not applicable');
                row.put('dueDate',        String.valueOf(Date.valueOf(sr.CreatedDate).format()));
                row.put('reviewUrl',      '/' + sr.Id + '?cancelURL=' + CancelPage);
                for (Amendment__c amnd : sr.Amendments__r) {
                    row.put('actionDetail', amnd.Full_Name__c + ' Passport No - ' + amnd.Passport_No__c + ' - ' + amnd.Nationality__r.Name);
                }
                rows.add(row);
            }
        }

        // ── Residence Visa Expiry ─────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Residence Visa Expiry') {
            for (Document_Details__c dd : cecList) {
                String  RenewalId = objcs.GetRecordTypeId(dd.DOCUMENT_TYPE__c + '-Renew');
                String  CancelId  = objcs.GetRecordTypeId(dd.DOCUMENT_TYPE__c + '-Cancel');
                Boolean SRExists  = false;
                if (MapSubmittedSRs.get(dd.Id) != null && MapSubmittedSRs.get(dd.Id).size() > 0) {
                    for (Service_Request__c sr : MapSubmittedSRs.get(dd.Id)) {
                        if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                    }
                }
                if (SRExists == false || System.test.isRunningTest()) {
                    if (dd.EXPIRY_DATE__c != null) {
                        String msg = 'Expiring';
                        if (dd.EXPIRY_DATE__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus',  'Awaiting renewal.');
                        row.put('renewUrl',        '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('cancelUrl',       '/' + SRPrefix + '/e?RecordType=' + CancelId);
                        row.put('actionType',      'Residence Visa Expiry');
                        row.put('recordTypeId',    RenewalId);
                        row.put('cancelRecTypeId', CancelId);
                        row.put('actionDetail',    dd.Passport_Name__c + ' - Visa ' + msg + ' on ' + dd.EXPIRY_DATE__c.format());
                        row.put('dueDate',         String.valueOf(dd.EXPIRY_DATE__c.format()));
                        rows.add(row);
                    }
                }
            }
        }

        // ── Identity Card Renewal ─────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Identity Card Renewal') {
            for (Document_Details__c dd : picList) {
                String  RenewalId = objcs.GetRecordTypeId(dd.DOCUMENT_TYPE__c + '-Renew');
                String  CancelId  = objcs.GetRecordTypeId(dd.DOCUMENT_TYPE__c + '-Cancel');
                Boolean SRExists  = false;
                if (MapSubmittedSRs.get(dd.Id) != null && MapSubmittedSRs.get(dd.Id).size() > 0) {
                    for (Service_Request__c sr : MapSubmittedSRs.get(dd.Id)) {
                        if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                    }
                }
                if (SRExists == false || System.test.isRunningTest()) {
                    if (dd.EXPIRY_DATE__c != null) {
                        String msg = 'Expiring';
                        if (dd.EXPIRY_DATE__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus',  'Awaiting renewal.');
                        row.put('renewUrl',        Label.customerNewPortal + '/new-visa?RecordType=' + RenewalId + '%26RecordTypeName=Renew_An_Employment_Card_For_An_Employee_On_Father_Husband_Sponsorship');
                        row.put('cancelUrl',       '/' + SRPrefix + '/e?RecordType=' + CancelId);
                        row.put('recordTypeId',    RenewalId);
                        row.put('cancelRecTypeId', CancelId);
                        row.put('actionType',      'Identity Card Renewal');
                        row.put('actionDetail',    dd.Passport_Name__c + ' - Identity Card ' + msg + ' on ' + dd.EXPIRY_DATE__c.format());
                        row.put('dueDate',         String.valueOf(dd.EXPIRY_DATE__c.format()));
                        rows.add(row);
                    }
                }
            }
        }

        // ── Establishment Card Renewal ────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Establishment Card Renewal') {
            for (Document_Details__c dd : estList) {
                String  RenewalId = objcs.GetRecordTypeId(dd.DOCUMENT_TYPE__c + '-Renew');
                Boolean SRExists  = false;
                if (MapSubmittedSRs.get(dd.Id) != null && MapSubmittedSRs.get(dd.Id).size() > 0) {
                    for (Service_Request__c sr : MapSubmittedSRs.get(dd.Id)) {
                        if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                    }
                }
                if (SRExists == false || System.test.isRunningTest()) {
                    if (dd.EXPIRY_DATE__c != null) {
                        String msg = 'Expiring';
                        if (dd.EXPIRY_DATE__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl',       '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('cancelUrl',      'not applicable');
                        row.put('recordTypeId',   RenewalId);
                        row.put('actionType',     'Establishment Card Renewal');
                        row.put('actionDetail',   'Establishment Card ' + msg + ' on ' + dd.EXPIRY_DATE__c.format());
                        row.put('dueDate',        String.valueOf(dd.EXPIRY_DATE__c.format()));
                        rows.add(row);
                    }
                }
            }
        }

        // ── Expired Health Insurance Details (1.10) ───────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Expired Health Insurance Details') {
            for (Document_Details__c dd : expiredHealthDocsList) {
                String  RenewalId = objcs.GetRecordTypeId(dd.DOCUMENT_TYPE__c);
                Boolean SRExists  = false;
                if (MapSubmittedSRs.get(dd.Id) != null && MapSubmittedSRs.get(dd.Id).size() > 0) {
                    for (Service_Request__c sr : MapSubmittedSRs.get(dd.Id)) {
                        if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                    }
                }
                if (SRExists == false || System.test.isRunningTest()) {
                    if (dd.Health_Insurance_Expiry_Date__c != null) {
                        String msg = 'Expiring';
                        if (dd.Health_Insurance_Expiry_Date__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl',       '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('cancelUrl',      'not applicable');
                        row.put('recordTypeId',   RenewalId);
                        row.put('actionType',     'Expired Health Insurance Details');
                        row.put('actionDetail',   dd.Contact__r.Name + ' - Health Insurance ' + msg + ' on ' + dd.Health_Insurance_Expiry_Date__c.format());
                        row.put('dueDate',        String.valueOf(dd.Health_Insurance_Expiry_Date__c.format()));
                        rows.add(row);
                    }
                }
            }
        }

        // ── Coffee Member Renewal (1.16) ──────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Coffee Member Renewal') {
            Boolean activeCoffeeMembershipExist = false;
            if (membershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Coffee Center') {
                        if (memDetails.End_Date__c > Coffee_Renewal_ExpDate_Config) {
                            activeCoffeeMembershipExist = true;
                        }
                    }
                }
            }
            if (activeCoffeeMembershipExist == false) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Coffee Center') {
                        String  RenewalId = objcs.GetRecordTypeId(memDetails.Problem_Code__c + '-Renewal'); //Coffee Membership-Renewal
                        Boolean SRExists  = false;
                        if (MapSubmittedSRs.get('Coffee Center') != null && MapSubmittedSRs.get('Coffee Center').size() > 0) {
                            for (Service_Request__c sr : MapSubmittedSRs.get('Coffee Center')) {
                                if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                            }
                        }
                        if (SRExists == false || System.test.isRunningTest()) {
                            String coffeeRcdTypeId = Schema.SObjectType.Application_Request__c
                                .getRecordTypeInfosByName().get('723-Commodity Coffee Centre Membership Renewal').getRecordTypeId();
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('renewUrl',       '/' + arPrefix + '/e?RecordType=' + coffeeRcdTypeId); //1.14
                            row.put('cancelUrl',      'not applicable');
                            row.put('recordTypeId',   coffeeRcdTypeId);
                            row.put('actionType',     'Coffee Member Renewal');
                            row.put('actionDetail',   'Coffee Membership ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate',        String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    } //if coffee
                }
            }
        }

        // ── Tradeflow Application (V1.27) ─────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Tradeflow Application') {
            if (!accList.isEmpty() && accList[0].Lead_Id__r.RecordType.DeveloperName == 'Commodities') {
                if (tfMemberships.isEmpty()) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Draft');
                    if (tfAR.isEmpty() || tfAR[0].External_Status_Code__c == 'Draft') {
                        row.put('renewUrl', '/apex/TFMembershipApplicationForm');
                    } else if (!tfAR.isEmpty()) {
                        row.put('renewUrl', '/' + tfAR[0].Id + '?nooverride=1');
                    }
                    row.put('actionType', 'Tradeflow Application');
                    rows.add(row);
                }
            }
        }

        // ── Tradeflow Renewal (1.21) ──────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Tradeflow Renewal') {
            Boolean activeTFMembershipExist = false;
            if (TFmembershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : TFmembershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'TF-Financier'    ||
                        memDetails.Problem_Code__c == 'TF-Owner'        ||
                        memDetails.Problem_Code__c == 'TF-Quality Inspector' ||
                        memDetails.Problem_Code__c == 'TF- Vault Operator'   ||
                        memDetails.Problem_Code__c == 'TF-Quality Inspector' ||
                        memDetails.Problem_Code__c == 'TF-Warehouse Keeper'  ||
                        memDetails.Problem_Code__c == 'TF-DGCX') { //V1.25
                        if (memDetails.End_Date__c > Tradeflow_Renewal_ExpDate_Config) {
                            activeTFMembershipExist = true;
                        }
                    }
                }
            }
            if (activeTFMembershipExist == false) {
                for (Membership_Detail__c memDetails : TFmembershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'TF-Financier'    ||
                        memDetails.Problem_Code__c == 'TF-Owner'        ||
                        memDetails.Problem_Code__c == 'TF-Quality Inspector' ||
                        memDetails.Problem_Code__c == 'TF- Vault Operator'   ||
                        memDetails.Problem_Code__c == 'TF-Quality Inspector' ||
                        memDetails.Problem_Code__c == 'TF-Warehouse Keeper'  ||
                        memDetails.Problem_Code__c == 'TF-DGCX') { //V1.25
                        String  RenewalId = objcs.GetRecordTypeId(memDetails.Problem_Code__c + '-Renewal'); //Coffee Membership-Renewal
                        Boolean SRExists  = false;
                        if (MapSubmittedSRs.get('Tradeflow Membership') != null && MapSubmittedSRs.get('Tradeflow Membership').size() > 0) {
                            for (Service_Request__c sr : MapSubmittedSRs.get('Tradeflow Membership')) {
                                if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                            }
                        }
                        if (SRExists == false || System.test.isRunningTest()) {
                            String tfRcdTypeId = Schema.SObjectType.Application_Request__c
                                .getRecordTypeInfosByName().get('716-Membership Renewal-TF').getRecordTypeId();
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('renewUrl',       '/' + arPrefix + '/e?RecordType=' + tfRcdTypeId); //1.14
                            row.put('cancelUrl',      'not applicable');
                            row.put('recordTypeId',   tfRcdTypeId);
                            row.put('actionType',     'Tradeflow Renewal');
                            row.put('actionDetail',   'Tradeflow Membership ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate',        String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    } //if coffee
                }
            }
        }

        // ── Auditor Renewal ───────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Auditor Renewal') {
            Boolean activeCoffeeMembershipExist = false;
            if (membershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Approved Auditor') {
                        if (memDetails.End_Date__c > Coffee_Renewal_ExpDate_Config) {
                            activeCoffeeMembershipExist = true;
                        }
                    }
                }
            }
            if (activeCoffeeMembershipExist == false) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Approved Auditor') {
                        String  RenewalId = Schema.SObjectType.Application_Request__c
                            .getRecordTypeInfosByName().get('113-Approved auditor renewal').getRecordTypeId();
                        Boolean SRExists  = false;
                        if (MapSubmittedARs.get('Approved Auditor') != null && MapSubmittedARs.get('Approved Auditor').size() > 0) {
                            for (Application_Request__c sr : MapSubmittedARs.get('Approved Auditor')) {
                                if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                            }
                        }
                        if (SRExists == false || System.test.isRunningTest()) {
                            String coffeeRcdTypeId = Schema.SObjectType.Application_Request__c
                                .getRecordTypeInfosByName().get('113-Approved auditor renewal').getRecordTypeId();
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('renewUrl',       '/a5f/e?RecordType=' + coffeeRcdTypeId); //1.14
                            row.put('cancelUrl',      'not applicable');
                            row.put('recordTypeId',   coffeeRcdTypeId);
                            row.put('actionType',     'Approved Auditor Renewal');
                            row.put('actionDetail',   'Approved Auditor ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate',        String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    } //if coffee
                }
            }
        }

        // ── KP Member Renewal (1.7) ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'KP Member Renewal') { //1.7
            //1.9 check if any active Kp Membership exists
            Boolean activeKpMembershipExist = false;
            if (membershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'KP Membership') { // v1.35
                        if (memDetails.End_Date__c > KP_Renewal_ExpDate_Config) {
                            activeKpMembershipExist = true;
                        }
                    }
                }
            }
            //1.9- add if condition(other logic existing, only if line added) if active kp mmeber not exists then create actions
            if (activeKpMembershipExist == false) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'KP Membership') { //1.18 Applicable for only KP Member records
                        String  RenewalId = objcs.GetRecordTypeId(memDetails.Problem_Code__c + '-Renewal'); //KP Membership-Renewal
                        Boolean SRExists  = false;
                        if (MapSubmittedSRs.get('KP Membership') != null && MapSubmittedSRs.get('KP Membership').size() > 0) {
                            for (Service_Request__c sr : MapSubmittedSRs.get('KP Membership')) {
                                if (sr.RecordTypeId == RenewalId) { SRExists = true; break; }
                            }
                        }
                        if (SRExists == false || System.test.isRunningTest()) {
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            //objActn.RenewUrl = '/'+arPrefix+'/e?RecordType='+RenewalId;  //1.14
                            row.put('renewUrl',       '/KPMemberRenewalPage?Id=' + memDetails.KP_Member__c); //1.25
                            row.put('cancelUrl',      'not applicable');
                            row.put('recordTypeId',   RenewalId);
                            row.put('actionType',     'KP Membership Renewal');
                            row.put('actionDetail',   'KP Membership ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate',        String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    }
                }
            }
        }

        // ── Clearing Agent (1.12) ─────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Clearing Agent') {
            //check if active clearing agent already declared
            Boolean activeClearingAgentExist = false;
            //as we have queried account with account id, always it will return one account only
            if (accList != null && accList.size() > 0 && accList[0].Is_KP_Member__c) {
                //if account is a kp member and clearing agent not exist then check
                if (accList[0].Clearing_Agents__r != null && accList[0].Clearing_Agents__r.size() > 0) {
                    activeClearingAgentExist = true;
                }
            } else { //if account is not a kp member - no need to display clearing agent action
                activeClearingAgentExist = true;
            }
            //if clearing agent not exist - then create a action
            if (activeClearingAgentExist == false) {
                String  clearingAgentRecordTypeId = objcs.GetRecordTypeId('Clearing Agent');
                Boolean SRExists = false;
                if (MapSubmittedSRs.get('X608_KP_Clearing_Agent') != null && MapSubmittedSRs.get('X608_KP_Clearing_Agent').size() > 0) {
                    SRExists = true;
                }
                if (SRExists == false || System.test.isRunningTest()) {
                    String clearingAgentId = Schema.SObjectType.Application_Request__c
                        .getRecordTypeInfosByName().get('608 KP Clearing Agent').getRecordTypeId();
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting update.');
                    row.put('actionType',     'Clearing Agent');
                    row.put('renewUrl',       '/a5f/e?RecordType=' + clearingAgentId); //1.14
                    row.put('recordTypeId',   clearingAgentRecordTypeId);
                    row.put('cancelUrl',      'not applicable');
                    row.put('actionDetail',   'Declare Clearing Agent');
                    row.put('dueDate',        'Due Now');
                    rows.add(row);
                }
            }
        }

        // ── Kp Terms and Conditions ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Kp Terms and Conditions') {
            //check if active clearing agent already declared
            Boolean termsCondAccepted = true;
            //as we have queried account with account id, always it will return one account only
            if (accList != null && accList.size() > 0 && accList[0].Is_KP_Member__c) {
                //if account is a kp member and clearing agent not exist then check
                if (accList[0].KP_Accounts__r != null && accList[0].KP_Accounts__r.size() > 0 &&
                    accList[0].KP_Accounts__r[0].Accepted_Terms_Conditions__c == false) {
                    termsCondAccepted = false;
                }
            } else { //if account is not a kp member
                termsCondAccepted = true;
            }
            //if clearing agent not exist - then create a action
            if (termsCondAccepted == false) {
                Map<String, Object> row = makeRow();
                row.put('externalStatus', 'Agree');
                row.put('actionType',     'Kp Terms and Condition');
                row.put('actionDetail',   'Please read and agree');
                row.put('dueDate',        'Due Now');
                row.put('cancelUrl',      'not applicable');
                row.put('renewUrl',       'not applicable');
                rows.add(row);
            }
        }

        // ── Sort + paginate ───────────────────────────────────────────────────
        response.totalCount = rows.size();
        if (String.isBlank(sortBy))        { sortBy        = 'dueDate'; }
        if (String.isBlank(sortDirection)) { sortDirection = 'asc';     }
        rows = sortRows(rows, sortBy, sortDirection);

        Integer startIdx = (offsetSize != null) ? offsetSize : 0;
        Integer endIdx   = (rowSize    != null) ? Math.min(startIdx + rowSize, rows.size()) : rows.size();
        for (Integer i = startIdx; i < endIdx; i++) {
            response.records.add(rows[i]);
        }
        return response;
    }

    // =========================================================================
    //  QUERY METHODS  –  one per data set, mirrors original getAllActions()
    // =========================================================================

    // v1.36 – exact dynamic SOQL from CLS_MyActionsController
    private static List<Step__c> querySteps(String strAccId) {
        return [
SELECT Id, SR__r.SR_Template__r.LightningService__c,
SR__r.SR_Template__r.Lightning_Migrated_Date__c,
SR__r.Submitted_Date__c, SR_Record_Type__c,
Name, SR__c, Application_Request__c,
Step_Name__c, SR_Step__c,
SR__r.Lease__r.Lease_Number__c,
SR_Step__r.Step_Template_Code__c,
SR__r.Contact_Name__c,
Application_Request__r.Contact_Name__c,
Application_Request__r.Name,
SR__r.Lease__c, SR__r.Name,
SR__r.External_Status_Name__c,
SR__r.finalizeAmendmentFlg__c,
Parent_SR__c,
SR__r.Parent_SR__r.Record_Type_Name__c,
SR__r.SR_Template__r.Portal_Service_Request_Name__c,
Application_Request__r.SR_Template__r.Portal_Service_Request_Name__c,
Summary__c,
Owner.Name,
SR__r.RecordType.DeveloperName,
SR__r.RecordTypeId,
Application_Request__r.RecordType.DeveloperName,
SR__r.Passport_Name__c,
Application_Request__r.Passport_Name__c,
Application_Request__r.Related_Inspection_Id__c,
CreatedDate,
Step_Status__c,
Status_Type__c,
SR__r.Current_Company_Type__c,
Parent_SR_Type__c,
SR_Type_Step__c
FROM Step__c
WHERE (SR__r.Customer__c = :strAccId OR Application_Request__r.Customer__c = :strAccId)
AND Owner.Name IN ('Client Entry User','Client Approver','MSA Counter Submissions')
AND Status_Type__c != 'End'
AND SR__r.IsCancelled__c = false
AND SR__r.Is_Rejected__c = false
AND SR__r.isClosedStatus__c = false
AND Application_Request__r.IsCancelled__c = false
AND Application_Request__r.Is_Rejected__c = false
AND Application_Request__r.isClosedStatus__c = false
ORDER BY CreatedDate DESC
];
       
    }

    private static List<License__c> queryLicenses(String strAccId, Date ThisDate, Date License_ExpDate_Config) {
        return [SELECT Id, Name, License_Expiry_Date__c, Account__r.Name
                FROM   License__c
                WHERE  Account__c = :strAccId
                  AND  ((((License_Expiry_Date__c >= :ThisDate AND License_Expiry_Date__c <= :License_ExpDate_Config)
                          OR License_Expiry_Date__c < :ThisDate)
                         AND License_Status__c = 'Active')
                        OR (License_Status__c = 'Expired' AND License_Expiry_Date__c < TODAY))];
    }

    // V1.39
    private static List<License_Permit__c> queryLicensePermits(String strAccId, Date insurnaceExpDateConfig) {
        return [SELECT Id, Name, Date_To__c, Account__r.Name, Account__c, License__c, License__r.Name
                FROM   License_Permit__c
                WHERE  Account__c = :strAccId
                  AND  Date_To__c <= :insurnaceExpDateConfig
                  AND  Permit_Status__c = 'Active'
                  AND  Permit_Type__c = 'Insurance'];
    }

    private static List<Lease__c> queryLeases(String strAccId, Date ThisDate, Date Lease_ExpDate_Config) {
        return [SELECT Id, Name, Space_Type__c, Lease_Termination_Date__c, Customer__r.Name, parent_lease__c, Lease_Number__c
                FROM   Lease__c
                WHERE  Customer__c = :strAccId
                  AND  ((Lease_Termination_Date__c >= :ThisDate AND Lease_Termination_Date__c <= :Lease_ExpDate_Config)
                         OR Lease_Termination_Date__c < :ThisDate)
                  AND  Sys_Special_Lease__c = false
                  AND  (Location__r.Space_Type__c = 'DBC' OR Location__r.Space_Type__c = 'OLA')
                  AND  Status__c = 'Active'
                  AND  Lease_Status__c = 'Final'
                  AND  RecordType.DeveloperName = 'Final_Lease'];
    }

    private static List<Document_Details__c> queryCECDocuments(String strAccId, Date ThisDate, Date CEC_ExpDate_Config) {
        return [SELECT Id, Passport_Name__c, Contact__r.Passport_Expiry_Date__c, Contact__r.Name,
                       Account__r.Name, Passport_Expiry_Date__c, EXPIRY_DATE__c, DOCUMENT_TYPE__c
                FROM   Document_Details__c
                WHERE  Account__c = :strAccId
                  AND  ((EXPIRY_DATE__c >= :ThisDate AND EXPIRY_DATE__c <= :CEC_ExpDate_Config) OR EXPIRY_DATE__c < :ThisDate)
                  AND  DOCUMENT_TYPE__c = 'CEC Number'
                  AND  Contact__c != null
                  AND  (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT  1000];
    }

    private static List<Document_Details__c> queryPICDocuments(String strAccId, Date ThisDate, Date PIC_ExpDate_Config) {
        //v1.5
        return [SELECT Id, Passport_Name__c, Contact__r.Passport_Expiry_Date__c, Contact__r.Name,
                       Account__r.Name, Passport_Expiry_Date__c, EXPIRY_DATE__c, DOCUMENT_TYPE__c
                FROM   Document_Details__c
                WHERE  Account__c = :strAccId
                  AND  ((EXPIRY_DATE__c >= :ThisDate AND EXPIRY_DATE__c <= :PIC_ExpDate_Config) OR EXPIRY_DATE__c < :ThisDate)
                  AND  DOCUMENT_TYPE__c = 'PIC'
                  AND  Contact__c != null
                  AND  (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT  1000];
    }

    private static List<Document_Details__c> queryEstablishmentCards(String strAccId, Date ThisDate, Date Establishment_ExpDate_Config) {
        return [SELECT Id, Passport_Name__c, Contact__r.Passport_Expiry_Date__c, Contact__r.Name,
                       Account__r.Name, Passport_Expiry_Date__c, EXPIRY_DATE__c, DOCUMENT_TYPE__c
                FROM   Document_Details__c
                WHERE  Account__c = :strAccId
                  AND  ((EXPIRY_DATE__c >= :ThisDate AND EXPIRY_DATE__c <= :Establishment_ExpDate_Config) OR EXPIRY_DATE__c < :ThisDate)
                  AND  DOCUMENT_TYPE__c = 'Establishment Card'
                  AND  (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT  1000];
    }

    // 1.10 change query limit from 1000 to 200
    private static List<Document_Details__c> queryHealthInsuranceDocs(String strAccId, Date threeMonthFrmNow) {
        return [SELECT Id, Passport_Name__c, Contact__r.Passport_Expiry_Date__c, Contact__r.Name,
                       Contact__r.Active_Employee__c, Account__r.Name, Passport_Expiry_Date__c,
                       Health_Insurance_Expiry_Date__c, DOCUMENT_TYPE__c
                FROM   Document_Details__c
                WHERE  Account__c = :strAccId
                  AND  Health_Insurance_Expiry_Date__c < :threeMonthFrmNow
                  AND  DOCUMENT_TYPE__c = 'Health Insurance'
                  AND  Contact__r.Active_Employee__c = true
                  AND  (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT  200];
    }

    // 1.12 added Is_KP_Member__c in soql // 1.27
    private static List<Account> queryAccount(String strAccId) {
        return [SELECT ThirdReminderDate__c, Final_Submission_Date__c, MOA_Issued_Date__c,
                       Financial_End_Date__c, Grace_Period_End__c, Business_Directory_Updated_Date__c,
                       Is_KP_Member__c, Lead_Id__r.RecordType.DeveloperName,
                       (SELECT Id, Name FROM Clearing_Agents__r),
                       (SELECT Id, Accepted_Terms_Conditions__c FROM KP_Accounts__r)
                FROM   Account
                WHERE  Id = :strAccId];
    }

    // 1.7, 1.9 – KP Membership / Coffee Center / Approved Auditor memberships
    private static List<Membership_Detail__c> queryKPCoffeeMemberships(String strAccId, Date ThisDate, Date KP_Renewal_ExpDate_Config) {
        return [SELECT Id, Name, Start_Date__c, Account__c, End_Date__c, Problem_Code__c,
                       Service_Request__c, KP_Member__c, Extended_Grace_Period_Date__c
                FROM   Membership_Detail__c
                WHERE  Problem_Code__c IN ('KP Membership', 'Coffee Center', 'Approved Auditor')
                  AND  Account__c = :strAccId
                  AND  ((End_Date__c >= :ThisDate AND End_Date__c <= :KP_Renewal_ExpDate_Config)
                         OR End_Date__c < :ThisDate OR End_Date__c > :KP_Renewal_ExpDate_Config)
                  AND  STATUS__c NOT IN ('Cancelled', 'Rejected', 'Terminated', 'Under Terminated', 'Inactive')
                ORDER  BY End_Date__c DESC];
    }

    // 1.21 – Tradeflow memberships
    private static List<Membership_Detail__c> queryTFMemberships(String strAccId, Date ThisDate, Date Tradeflow_Renewal_ExpDate_Config) {
        return [SELECT Id, Name, Start_Date__c, Account__c, End_Date__c, Problem_Code__c,
                       Service_Request__c, Applicant_Type__c, Extended_Grace_Period_Date__c //1.33
                FROM   Membership_Detail__c
                WHERE  Problem_Code__c IN ('TF-Financier', 'TF-Owner', 'TF-Quality Inspector',
                                           'TF- Vault Operator', 'TF-Warehouse Keeper', 'TF-DGCX') //V1.23
                  AND  Account__c = :strAccId
                  AND  ((End_Date__c >= :ThisDate AND End_Date__c <= :Tradeflow_Renewal_ExpDate_Config)
                         OR End_Date__c < :ThisDate OR End_Date__c > :Tradeflow_Renewal_ExpDate_Config)
                  AND  End_Date__c > :ThisDate.addYears(-1) //V1.24
                  AND  STATUS__c NOT IN ('Cancelled', 'Rejected', 'Terminated', 'Under Terminated', 'Inactive')
                ORDER  BY End_Date__c DESC];
    }

    // v1.26 – UBO relationships
    private static List<Relationship__c> queryUBORelationships(String strAccId) {
        return [SELECT Id, Relationship_Type__c, Object_Contact__c, Object_Account__c,
                       Object_Account__r.UBO_Declared_On__c, Subject_Account__r.UBO_Notification_Date__c,
                       Subject_Account__c, Active__c, UBO_Of__c
                FROM   Relationship__c
                WHERE  Subject_Account__c = :strAccId
                  AND  (Active__c = true OR Ter_Date__c > TODAY)
                  AND  Relationship_Type__c IN ('ShareHolder Of', 'PARENT OF')
                  AND  Object_Account__c != null
                  AND  Object_Account__r.UBO_Declared_On__c = null
                  AND  Subject_Account__r.UBO_Notification_Date__c != null
                  AND  Subject_Account__r.UBO_Notification_Date__c <= TODAY];
    }

    private static List<Service_Request__c> queryUBOServiceRequests(String strAccId) {
        return [SELECT Id FROM Service_Request__c
                WHERE  Customer__c = :strAccId
                  AND  RecordType.DeveloperName = 'X291_Declare_Ultimate_Beneficial_Owner'
                  AND  Submitted_Date__c != null
                  AND  isClosedStatus__c = false
                  AND  IsCancelled__c = false
                  AND  Is_Rejected__c = false];
    }

    // v1.28
    private static List<Inspection__c> queryInspections(String strAccId) {
        return [SELECT Id, Physical_Inspection_Request__r.Name, Remote_Inspection_Start_Date__c,
                       Physical_Inspection_Request__c, All_Violations__c, Status__c,
                       Total_Penalty_Violations_in_AED__c, RecordType.DeveloperName,
                       Remote_Inspection_Request__c,
                       Physical_Inspection_Request__r.External_Status_Name__c,
                       Remote_Inspection_Request__r.External_Status_Name__c
                FROM   Inspection__c
                WHERE  Company_Name__c = :strAccId
                  AND  ((RecordType.DeveloperName = 'Physical_Inspection'
                         AND Physical_Inspection_Request__c != null
                         AND Physical_Inspection_Request__r.External_Status_Name__c = 'Draft')
                     OR (RecordType.DeveloperName = 'Remote_Inspection'
                         AND (Remote_Inspection_Request__c = null
                              OR Remote_Inspection_Request__r.External_Status_Name__c = 'Draft')))];
    }

    private static List<SR_Price_Item__c> querySRPriceItems(String strAccId, Date threeMonthFrmNow, Date dueDate) {
        return [SELECT Id, ServiceRequest__r.RecordType.Name, Due_Date__c, Name
                FROM   SR_Price_Item__c
                WHERE  Package_Subscription__c != null
                  AND  Status__c = 'Invoiced'
                  AND  Term_Name__c != 'Immediate'
                  AND  X2nd_Installment__c != null
                  AND  Due_Date__c < :threeMonthFrmNow
                  AND  Due_Date__c > :dueDate
                  AND  ServiceRequest__r.RecordType.Name = '201-New Company Application L2L'
                  AND  ServiceRequest__r.Customer__c = :strAccId
                  AND  DDS_Mandate_Created__c = false
                  AND  DDS_Not_Required__c = false];
    }

    private static List<Lease__c> queryDDSLeases(String strAccId, Date threeMonthFrmNow, Date dueDate) {
        return [SELECT Id, Name, Lease_Termination_Date__c, Customer__r.Name, Lease_Number__c, Request_Type__c,
                       (SELECT Id, Name, Installment_Amount__c, Tax_Amount__c, Price__c, Start_Date__c,
                               Is_Final__c, Transaction_Date__c
                        FROM   Lease_Payment_Terms1__r
                        WHERE  LPT_Status__c = 'Processing'
                          AND  Is_Final__c = true
                          AND  (Payment_Purpose__c = 'Rent' OR Payment_Purpose__c = 'Service Charge')
                          AND  ((Start_Date__c < :threeMonthFrmNow AND Transaction_Date__c < :threeMonthFrmNow) OR DDS_Opt_In__c = true)
                          AND  Start_Date__c > :dueDate
                          AND  Transaction_Date__c > :dueDate
                          AND  Installment_Amount__c > 0
                          AND  RecordType.Name = 'Lease Payment Lines'
                          AND  DDS_Mandate_Created__c = false
                          AND  DDS_Not_Required__c = false)
                FROM   Lease__c
                WHERE  Status__c = 'Active'
                  AND  RecordType.Name = 'Final Lease'
                  AND  Lease_Status__c = 'Final'
                  AND  Customer__c = :strAccId
                  AND  (NOT Building_Name_F__c LIKE '%ONE JLT%')];
    }

    // V1.27 – Tradeflow Application inline queries (extracted into methods)
    private static List<Membership_Detail__c> queryTFMembershipsForApplication(Id accId) {
        return [SELECT Id FROM Membership_Detail__c
                WHERE  Account__c = :accId
                  AND  Problem_Code__c LIKE '%TF-%'];
    }

    private static List<Application_Request__c> queryTFApplicationRequests(Id accId) {
        return [SELECT Id, External_Status_Code__c FROM Application_Request__c
                WHERE  Record_Type_Name__c = 'X715_Membership_Form_TF'
                  AND  Customer__c = :accId
                  AND  External_Status_Code__c NOT IN ('Closed', 'Cancelled', 'Rejected')];
    }

    // Submitted SRs map (exact logic from CLS_MyActionsController)
    private static Map<String, List<Service_Request__c>> queryMapSubmittedSRs(String strAccId) {
        Map<String, List<Service_Request__c>> MapSubmittedSRs = new Map<String, List<Service_Request__c>>();
        Set<String> setRecordTypes = new Set<String>();
        if (My_Actions_CS__c.getAll() != null) {
            for (My_Actions_CS__c cs : My_Actions_CS__c.getAll().values()) {
                setRecordTypes.add(cs.RecordType_API_Name__c);
            }
        }
        if (!setRecordTypes.isEmpty()) {
            String DraftStatus = 'Draft';
            String strQuery = 'Select Id,Membership_Number__c,RecordTypeId,RecordType.DeveloperName,Document_Detail__c,Contact__c,License__c,Lease__c,Lease__r.parent_lease__c, Membership_Type__c from Service_Request__c where Customer__c=:strAccId and RecordType.DeveloperName IN:setRecordTypes and External_Status_Name__c!=:DraftStatus and IsClosedStatus__c = false and Is_Rejected__c = false and IsCancelled__c = false';
            for (Service_Request__c sr : Database.query(strQuery)) {
                List<Service_Request__c> lstSR = new List<Service_Request__c>();
                if (sr.Document_Detail__c != null) {
                    if (MapSubmittedSRs.get(sr.Document_Detail__c) != null) { lstSR = MapSubmittedSRs.get(sr.Document_Detail__c); }
                    lstSR.add(sr); MapSubmittedSRs.put(sr.Document_Detail__c, lstSR);
                } else if (sr.License__c != null) {
                    if (MapSubmittedSRs.get(sr.License__c) != null) { lstSR = MapSubmittedSRs.get(sr.License__c); }
                    lstSR.add(sr); MapSubmittedSRs.put(sr.License__c, lstSR);
                } else if (sr.Lease__c != null) {
                    if (MapSubmittedSRs.get(sr.Lease__c) != null) { lstSR = MapSubmittedSRs.get(sr.Lease__c); }
                    lstSR.add(sr); MapSubmittedSRs.put(sr.Lease__c, lstSR);
                    if (sr.Lease__r.parent_lease__c != null) {
                        lstSR = MapSubmittedSRs.get(sr.Lease__r.parent_lease__c) != null ? MapSubmittedSRs.get(sr.Lease__r.parent_lease__c) : new List<Service_Request__c>();
                        lstSR.add(sr); MapSubmittedSRs.put(sr.Lease__r.parent_lease__c, lstSR);
                    }
                } else if (sr.Membership_Type__c == 'KP Membership') { //1.7
                    if (MapSubmittedSRs.get('KP Membership') != null) { lstSR = MapSubmittedSRs.get('KP Membership'); }
                    lstSR.add(sr); MapSubmittedSRs.put('KP Membership', lstSR);
                } else if (sr.RecordType.DeveloperName == 'X608_KP_Clearing_Agent') { //1.12
                    lstSR = MapSubmittedSRs.get('X608_KP_Clearing_Agent') != null ? MapSubmittedSRs.get('X608_KP_Clearing_Agent') : new List<Service_Request__c>();
                    lstSR.add(sr); MapSubmittedSRs.put('X608_KP_Clearing_Agent', lstSR);
                } else if (sr.Membership_Type__c == 'TF-Financier' || sr.Membership_Type__c == 'TF-Owner' ||
                           sr.Membership_Type__c == 'TF-Quality Inspector' || sr.Membership_Type__c == 'TF- Vault Operator' ||
                           sr.Membership_Type__c == 'TF-Warehouse Keeper') { //1.21
                    if (MapSubmittedSRs.get('Tradeflow Membership') != null) { lstSR = MapSubmittedSRs.get('Tradeflow Membership'); }
                    lstSR.add(sr); MapSubmittedSRs.put('Tradeflow Membership', lstSR);
                }
            }
        }
        return MapSubmittedSRs;
    }

    // Submitted ARs map
    private static Map<String, List<Application_Request__c>> queryMapSubmittedARs(String strAccId) {
        Map<String, List<Application_Request__c>> MapSubmittedARs = new Map<String, List<Application_Request__c>>();
        Set<String> setRecordTypes = new Set<String>();
        if (My_Actions_CS__c.getAll() != null) {
            for (My_Actions_CS__c cs : My_Actions_CS__c.getAll().values()) {
                setRecordTypes.add(cs.RecordType_API_Name__c);
            }
        }
        if (!setRecordTypes.isEmpty()) {
            String strQuery = 'Select Id,Membership_Number__c,RecordTypeId,RecordType.DeveloperName, Membership_Type__c from Application_Request__c where Customer__c=:strAccId and RecordType.DeveloperName IN:setRecordTypes and IsClosedStatus__c = false and Is_Rejected__c = false and IsCancelled__c = false';
            for (Application_Request__c ar : Database.query(strQuery)) {
                List<Application_Request__c> lstSR = new List<Application_Request__c>();
                if (ar.Membership_Type__c == 'Approved Auditor') {
                    if (MapSubmittedARs.get('Approved Auditor') != null) { lstSR = MapSubmittedARs.get('Approved Auditor'); }
                    lstSR.add(ar); MapSubmittedARs.put('Approved Auditor', lstSR);
                } else if (ar.Membership_Type__c == 'KP Membership') {
                    if (MapSubmittedARs.get('KP Membership') != null) { lstSR = MapSubmittedARs.get('KP Membership'); }
                    lstSR.add(ar); MapSubmittedARs.put('KP Membership', lstSR);
                } else if (ar.RecordType.DeveloperName == 'X608_KP_Clearing_Agent') {
                    lstSR = MapSubmittedARs.get('X608_KP_Clearing_Agent') != null ? MapSubmittedARs.get('X608_KP_Clearing_Agent') : new List<Application_Request__c>();
                    lstSR.add(ar); MapSubmittedARs.put('X608_KP_Clearing_Agent', lstSR);
                } else if (ar.Membership_Type__c == 'TF-Financier' || ar.Membership_Type__c == 'TF-Owner' ||
                           ar.Membership_Type__c == 'TF-Quality Inspector' || ar.Membership_Type__c == 'TF- Vault Operator' ||
                           ar.Membership_Type__c == 'TF-Warehouse Keeper') {
                    if (MapSubmittedARs.get('Tradeflow Membership') != null) { lstSR = MapSubmittedARs.get('Tradeflow Membership'); }
                    lstSR.add(ar); MapSubmittedARs.put('Tradeflow Membership', lstSR);
                }
            }
        }
        return MapSubmittedARs;
    }

    // v1.6 – Draft KYC SRs
    private static List<Service_Request__c> queryDraftKYCSRs(String strAccId) {
        List<Service_Request__c> lstDraftSRs = new List<Service_Request__c>();
        if (String.isNotBlank(strAccId)) {
            for (Service_Request__c sr : [
                SELECT Id, Name, CreatedDate, Membership_Number__c, Sys_AnnualKYCSR__c,
                       RecordType.DeveloperName, External_Status_Name__c,
                       (SELECT Id, Full_Name__c, Nationality__r.Name, Passport_No__c FROM Amendments__r LIMIT 1)
                FROM   Service_Request__c
                WHERE  Customer__c = :strAccId
                  AND  External_Status_Name__c = 'Draft'
                  AND  RecordType.DeveloperName IN ('Manage_KYC_and_E_Sign_Subscription')
            ]) {
                if (sr.RecordType.DeveloperName == 'Manage_KYC_and_E_Sign_Subscription' && sr.Sys_AnnualKYCSR__c == false) {
                    lstDraftSRs.add(sr);
                }
            }
        }
        return lstDraftSRs;
    }

    private static String getAccountIdForUser(String userId) {
        List<User> u = [SELECT Account_Id__c FROM User WHERE Id = :userId LIMIT 1];
        return (!u.isEmpty() && u[0].Account_Id__c != null) ? u[0].Account_Id__c : null;
    }

    // =========================================================================
    //  COLUMN DEFINITIONS
    // =========================================================================
    private static List<Map<String, Object>> buildMyActionsColumns() {
        return new List<Map<String, Object>>{
            makeCol('SR / Ref No.', 'srNumber',       'button', true),
            makeCol('Category',  'actionType',     'text', true),
             makeCol('Action Details',       'externalStatus', 'text', true),
         //   makeCol('Summary',      'actionDetail',   'text', false),
            makeCol('Due Date',     'dueDate',        'text', true)
          // makeCol('Required Action',       'reviewUrl',      'url',  false)
        //    makeCol('Action',       'actionUrl',      'url',  false)
        };
    }

    private static Map<String, Object> makeCol(String label, String fieldName, String type, Boolean sortable) {
        return new Map<String, Object>{ 'label' => label, 'fieldName' => fieldName, 'type' => type, 'sortable' => sortable };
    }

    private static Map<String, Object> makeRow() {
        return new Map<String, Object>();
    }

    // =========================================================================
    //  UTILITIES
    // =========================================================================
    private static Integer getParamInt(Map<String, System_Parameters__c> params, String key, Integer defaultVal) {
        return (params.containsKey(key) && params.get(key).Value__c != null && params.get(key).Value__c.isNumeric())
            ? Integer.valueOf(params.get(key).Value__c) : defaultVal;
    }

    private static List<Map<String, Object>> sortRows(List<Map<String, Object>> rows, String sortBy, String sortDirection) {
        Boolean ascCheck = sortDirection.equalsIgnoreCase('asc');
        for (Integer i = 1; i < rows.size(); i++) {
            Map<String, Object> cur  = rows[i];
            String              curV = String.valueOf(cur.get(sortBy) != null ? cur.get(sortBy) : '');
            Integer j = i - 1;
            while (j >= 0) {
                String cmpV = String.valueOf(rows[j].get(sortBy) != null ? rows[j].get(sortBy) : '');
                if (ascCheck ? cmpV.compareTo(curV) > 0 : cmpV.compareTo(curV) < 0) {
                    rows[j + 1] = rows[j]; j--;
                } else { break; }
            }
            rows[j + 1] = cur;
        }
        return rows;
    }

   
}