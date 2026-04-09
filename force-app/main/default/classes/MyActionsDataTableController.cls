/**
 * Name        : MyActionsDataTableController
 * Description : AuraEnabled controller that returns MyActions data as LWC lightning-datatable
 *               columns + records. Ported from CLS_MyActionsController (Visualforce).
 *
 */
public without sharing class MyActionsDataTableController {
    
    // =========================================================================
    // Response wrapper
    // =========================================================================
    public class DataTableResponse {
        @AuraEnabled public List<Map<String, Object>> records = new List<Map<String, Object>>();
        @AuraEnabled public List<Map<String, Object>> columns = new List<Map<String, Object>>();
        @AuraEnabled public Integer totalCount = 0;
    }
    
    // =========================================================================
    // getMyWorkDataTableRecords  – portal My Actions list ad my request list
    // =========================================================================
    @AuraEnabled(cacheable=true)
    public static DataTableResponse getMyWorkDataTableRecords (String objectName, String fieldSetName,String  sortBy, String  sortDirection,  Integer rowSize, Integer offsetSize , Boolean isRequestPage) {
        
        // Default filtervalue to 'none' (same as VF page default) if not supplied
        // if (String.isBlank(filtervalue)) { filtervalue = 'none'; }
        
        
        DataTableResponse response = new DataTableResponse();
        String strAccId = getAccountIdForUser(UserInfo.getUserId());
        if (String.isBlank(strAccId)) {
            return response;
        }
        
        if (isRequestPage) {
            response = fetchServiceRequestData(objectName, fieldSetName,sortBy,sortDirection, rowSize, offsetSize, strAccId);
        } else {
            response = fetchMyActionData(sortBy,sortDirection, rowSize, offsetSize, strAccId);
        }
        
        return response;
        
    }
    
    private static DataTableResponse fetchServiceRequestData(String objectName, String fieldSetName,String  sortBy, String  sortDirection, Integer rowSize, Integer offsetSize, String strAccId) {
        
        DataTableResponse response = new DataTableResponse();
        // Get Object
        Schema.SObjectType objType = Schema.getGlobalDescribe().get(objectName);
        Schema.DescribeSObjectResult describeResult = objType.getDescribe();
        system.debug('objType'+objType);
        system.debug('describeResult'+describeResult);
        
        // Get FieldSet
        Schema.FieldSet fieldSet = describeResult.fieldSets.getMap().get(fieldSetName);
        system.debug('fieldSet'+fieldSet);
        
        List<String> fieldPaths = new List<String>();
        
        for (Schema.FieldSetMember f : fieldSet.getFields()) {
            fieldPaths.add(f.getFieldPath());
            
            Map<String, String> col = new Map<String, String>();
            response.columns.add(new Map<String, Object>{
                'label'     => f.getLabel(),
                'fieldName' => f.getFieldPath(),
                'type'      => String.valueOf(f.getType()).toLowerCase(),
                'sortable'  => true
            });
            
        }
        if (String.isBlank(sortBy) && !fieldPaths.isEmpty()) {
            sortBy = fieldPaths[0];   // first fieldset column
            sortDirection = 'DESC';
        }
        fieldPaths.add('finalizeAmendmentFlg__c');
        fieldPaths.add('Record_Type_Name__c');
        fieldPaths.add('RecordTypeId');
        // Build SOQL
        String query = 'SELECT Id, ' + String.join(fieldPaths, ',') + ' FROM ' + objectName + ' WHERE Customer__c = :strAccId';
        
        if (String.isNotBlank(sortBy)) {
            query += ' ORDER BY ' + sortBy;
            if (String.isNotBlank(sortDirection)) {
                query += ' ' + sortDirection;
            }
        }
        if (rowSize != null) {
            query += ' LIMIT ' + rowSize;
        }
        if(offsetSize != null){
            query += ' OFFSET ' + offsetSize;
        }
        
        
        system.debug('query'+query);
        
        List<SObject> records = Database.query(query);
        
        // Convert records to Map
        for (SObject sob : records) {
            response.records.add(buildRow(sob, fieldPaths));
        }
        response.totalCount = response.records.size();
        
        return response;
        
        
    }
    private static DataTableResponse fetchMyActionData(String  sortBy, String  sortDirection, Integer rowSize, Integer offsetSize, String strAccId) {
        
        DataTableResponse response = new DataTableResponse();
        
        response.columns = buildMyActionsColumns();
        String  filtervalue = 'none';
        
        Date ThisDate = System.today();
        String SRPrefix = Service_Request__c.sObjectType.getDescribe().getKeyPrefix();
        String arPrefix = Application_Request__c.sObjectType.getDescribe().getKeyPrefix();
        String CancelPage = 'PortalHome';
        
        MyActionsUtilcls objcs = new MyActionsUtilcls();
        
        // ── Configurable durations from System_Parameters__c ─────────────────
        Map<String, Date> expDates = getAllExpiryDates();
        
        Date Establishment_ExpDate_Config = expDates.get('Establishment');
        Date CEC_ExpDate_Config = expDates.get('CEC');
        Date PIC_ExpDate_Config = expDates.get('PIC');
        Date Lease_ExpDate_Config = expDates.get('Lease');
        Date License_ExpDate_Config = expDates.get('License');
        Date insurnaceExpDateConfig = expDates.get('Insurance');
        Date KP_Renewal_ExpDate_Config = expDates.get('KP');
        Date Coffee_Renewal_ExpDate_Config = expDates.get('Coffee');
        Date Tradeflow_Renewal_ExpDate_Config = expDates.get('Tradeflow');
        
        Date threeMonthFrmNow = System.today().addMonths(3);
        Date dueDate = System.today().addDays(7);
        
        Map<String, Set<Id>> MapSubmittedSRs = queryMapSubmittedSRs(strAccId);
        Map<String, List<Application_Request__c>> MapSubmittedARs = queryMapSubmittedARs(strAccId);
        List<Service_Request__c> lstDraftSRs = queryDraftKYCSRs(strAccId);
        
        // ── All data sets via dedicated query methods ─────────────────────────
        List<Step__c> stepsList = querySteps(strAccId);
        List<License__c> licList = queryLicenses(strAccId, ThisDate, License_ExpDate_Config);
        List<License_Permit__c> licensePermitList = queryLicensePermits(strAccId, insurnaceExpDateConfig);
        List<Lease__c> leaseList = queryLeases(strAccId, ThisDate, Lease_ExpDate_Config);
        List<Document_Details__c> cecList = queryCECDocuments(strAccId, ThisDate, CEC_ExpDate_Config);
        List<Document_Details__c> picList = queryPICDocuments(strAccId, ThisDate, PIC_ExpDate_Config);
        List<Document_Details__c> estList = queryEstablishmentCards(strAccId, ThisDate, Establishment_ExpDate_Config);
        List<Document_Details__c> expiredHealthDocsList = queryHealthInsuranceDocs(strAccId, threeMonthFrmNow);
        List<Account> accList = queryAccount(strAccId);
        List<Membership_Detail__c> membershipDetailsList = queryKPCoffeeMemberships(strAccId, ThisDate, KP_Renewal_ExpDate_Config);
        List<Membership_Detail__c> TFmembershipDetailsList = queryTFMemberships(strAccId, ThisDate, Tradeflow_Renewal_ExpDate_Config);
        List<Relationship__c> relationships = queryUBORelationships(strAccId);
        List<Service_Request__c> requests = queryUBOServiceRequests(strAccId);
        List<Inspection__c> inspLst = queryInspections(strAccId);
        List<SR_Price_Item__c> srpList = querySRPriceItems(strAccId, threeMonthFrmNow, dueDate);
        List<Lease__c> leaseActionList = queryDDSLeases(strAccId, threeMonthFrmNow, dueDate);
        
        // Tradeflow Application inline queries
        List<Membership_Detail__c> tfMemberships = new List<Membership_Detail__c>();
        List<Application_Request__c> tfAR = new List<Application_Request__c>();
        if (!accList.isEmpty() && accList[0].Lead_Id__r.RecordType.DeveloperName == 'Commodities') {
            Id accId = accList[0].Id;
            tfMemberships = queryTFMembershipsForApplication(accId);
            if (tfMemberships.isEmpty()) {
                tfAR = queryTFApplicationRequests(accId);
            }
        }
        
        // ── violation inspection sets ───────────────────────
        Set<Id> remoteInsSet = new Set<Id>();
        Set<Inspection__c> violationSet = new Set<Inspection__c>();
        for (Inspection__c inspection : inspLst) {
            if (inspection.RecordType.DeveloperName == 'Remote_Inspection' &&
                (inspection.Remote_Inspection_Request__c == null ||
            inspection.Remote_Inspection_Request__r.External_Status_Name__c.equalsIgnoreCase('Draft'))) {
                remoteInsSet.add(inspection.Id);
            }
            if (inspection.RecordType.DeveloperName == 'Physical_Inspection' &&
                inspection.Physical_Inspection_Request__c != null &&
            inspection.Physical_Inspection_Request__r.External_Status_Name__c.equalsIgnoreCase('Draft')) {
                violationSet.add(inspection);
            }
        }
        
        // ── Build action rows ─────────────────────────────────────────────────
        List<Map<String, Object>> rows = new List<Map<String, Object>>();
        
        // ── Remote Inspection + Physical Inspection (violations) ─────────────
        if (filtervalue == 'none' || filtervalue == 'Remote Inspection') {
            if (!remoteInsSet.isEmpty()) {
                for (Id remoteInspId : remoteInsSet) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting renewal.');
                    row.put('actionDetail', 'To ensure that member companies are in compliance with DMCC free zone rules and regulations, please start the remote inspection process by clicking the action link and filling the details.');
                    row.put('actionUrl', '/RemoteInspectionPage?Id=' + remoteInspId);
                    row.put('cancelUrl', 'not applicable');
                    row.put('dueDate', 'Due Now');
                    row.put('actionType', 'Remote Inspection');
                    rows.add(row);
                }
            }
            if (!violationSet.isEmpty()) {
                for (Inspection__c violation : violationSet) {
                    Map<String, Object> row = makeRow();
                    row.put('actionDetail', 'Please respond to the violation notification.');
                    row.put('externalStatus', 'Awaiting comments on the violations imposed.');
                    row.put('actionUrl', '/ViolationPage?Id=' + violation.Id + '&stepId=' + violation.Physical_Inspection_Request__c);
                    row.put('srNumber', violation.Physical_Inspection_Request__r.Name);
                    row.put('cancelUrl', 'not applicable');
                    row.put('dueDate', 'Due Now');
                    row.put('actionType', 'Physical Inspection');
                    rows.add(row);
                }
            }
        }
        
        // ── Ultimate Beneficial Owner ────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Ultimate Beneficial Owner') {
            if (relationships.isEmpty() == false && requests.isEmpty()) {
                String declareUBORecId = Service_Request__c.SobjectType.getDescribe()
                    .getRecordTypeInfosByDeveloperName()
                    .get('X291_Declare_Ultimate_Beneficial_Owner').getRecordTypeId();
                if (MapSubmittedSRs.containsKey('X291_Declare_Ultimate_Beneficial_Owner') == false) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting update');
                    row.put('actionType', 'Declare Ultimate Beneficial Owner');
                    row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + declareUBORecId);
                    row.put('recordTypeId', declareUBORecId);
                    row.put('cancelUrl', 'not applicable');
                    row.put('actionDetail', 'As per UAE Federal regulation, the member companies required to update UBO details for their corporate shareholder / parent company.');
                    row.put('dueDate', 'Due Now');
                    rows.add(row);
                }
            }
        }
        
        // ── DDS Mandate ───────────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'DDS Mandate') {
            if (!srpList.isEmpty()) {
                for (SR_Price_Item__c srPriceitem : srpList) {
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting Registeration');
                    row.put('actionType', 'DDS Payment Option');
                    row.put('renewUrl', '/apex/DDSDetailPage?srpId=' + srPriceitem.Id);
                    row.put('cancelUrl', 'not applicable');
                    row.put('reviewUrl', srPriceitem.Id);
                    row.put('actionDetail', 'DDS Register for Package Subscription - ' + srPriceitem.Name);
                    row.put('dueDate', 'Due Now');
                    rows.add(row);
                }
            }
            if (!leaseActionList.isEmpty()) {
                for (Lease__c ddsLease : leaseActionList) {
                    if (!ddsLease.Lease_Payment_Terms1__r.isEmpty()) {
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting Registeration');
                        row.put('actionType', 'DDS Payment Option');
                        row.put('renewUrl', '/apex/DDSDetailPage?leaseId=' + ddsLease.Id);
                        row.put('cancelUrl', 'not applicable');
                        row.put('reviewUrl', ddsLease.Id);
                        row.put('actionDetail', ddsLease.Lease_Number__c + ' - DDS Register for Rent or Service Charge Payment');
                        row.put('dueDate', 'Due Now');
                        rows.add(row);
                    }
                }
            }
        }
        
        // ── Pending Step ──────────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Pending Step') {
            for (Step__c step : stepsList) {
                if (step.SR__r.RecordType.DeveloperName != 'X450_Economic_Substance_Notification') { //1.34 added filter for ESR
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting more info or documents re-upload.');
                    row.put('step', step);
                    
                    if (step.SR__c != null) { //v1.28
                        row.put('recordId', step.SR__c);
                        row.put('srNumber', step.SR__r.Name);
                        
                        SR_Template__c srTempalte = new SR_Template__c();
                        Service_Request__c stepSR = new Service_Request__c();
                        stepSR.Id = step.SR__c;
                        stepSR.RecordTypeId = step.SR__r.RecordTypeId;
                        stepSR.finalizeAmendmentFlg__c = step.SR__r.finalizeAmendmentFlg__c;
                        stepSR.SR_Template__r = srTempalte;
                        srTempalte.SR_RecordType_API_Name__c = step.SR__r.RecordType.DeveloperName;
                        
                        // row.put('customUrl', CLS_ServicesController.getEditLightningURL(step.SR__c, step.SR__r.Name, 'service-request', stepSR));
                        if ((step.SR__r.RecordType.DeveloperName == 'Compliance_Approval' ||
                            step.SR__r.RecordType.DeveloperName == 'State_Security_Approval') &&
                            step.SR__r.Parent_SR__c != null &&
                        Constants.LIGHTNING_PARENT_SR_RT.contains(step.SR__r.Parent_SR__r.Record_Type_Name__c)) {
                            row.put('customUrl', Label.NewLEXSwithURL + '/services-steps?id=' + step.Parent_SR__c); //V1.45
                        }
                        row.put('isLightningService', step.SR__r.SR_Template__r.LightningService__c); // v1.36
                        
                        if (step.SR__r.SR_Template__r.LightningService__c ||
                            (step.SR__r.Current_Company_Type__c == 'Freelance' &&
                            (step.SR__r.RecordType.DeveloperName == 'Renew_An_Employee_Residence_Permit_Visa' ||
                        step.SR__r.RecordType.DeveloperName == 'New_Employment_Visa_V3'))) { //1.40
                            //V1.47 Start
                            String srType = (step.Parent_SR__c != null) ? step.Parent_SR_Type__c : step.SR_Type_Step__c;
                            if (step.SR__r.SR_Template__r.LightningService__c &&
                                (srType == 'New_Employment_Visa_Split_Price_V3' ||
                                srType == 'Employment card (employee on father/husband sponsorship)' ||
                            srType == 'Employment card renewal (employee on father/husband sponsorship)')) {
                                Date lightningDate = step.SR__r.SR_Template__r.Lightning_Migrated_Date__c;
                                Date srSubmittedDate = step.SR__r.Submitted_Date__c;
                                if (srSubmittedDate != null && lightningDate != null && srSubmittedDate < lightningDate) {
                                    row.put('reviewUrl', '/' + step.Id + '?cancelURL=' + CancelPage);
                                    Id srId = step.Parent_SR__c != null ? step.Parent_SR__c : step.SR__c;
                                    row.put('customUrl', '/' + srId + '?cancelURL=' + CancelPage);
                                } else {
                                    Id srId = step.Parent_SR__c != null ? step.Parent_SR__c : step.SR__c;
                                    row.put('reviewUrl', Label.NewLEXSwithURL + '/service-request/' + srId);
                                }
                            }
                            //V1.47 End
                            else {
                                //      row.put('reviewUrl', CLS_ServicesController.getEditLightningURL(step.Id, step.Name, 'step', stepSR)); //V1.45
                            }
                        } else if ((step.SR__r.RecordType.DeveloperName == 'Compliance_Approval' ||
                        step.SR__r.RecordType.DeveloperName == 'State_Security_Approval') &&
                            step.SR__r.Parent_SR__c != null &&
                        Constants.LIGHTNING_PARENT_SR_RT.contains(step.SR__r.Parent_SR__r.Record_Type_Name__c)) {
                            row.put('reviewUrl', Label.NewLEXSwithURL + '/services-steps?id=' + step.Parent_SR__c); //V1.45
                        } else {
                            row.put('reviewUrl', '/' + step.Id + '?cancelURL=' + CancelPage);
                        }
                        
                    } else if (step.Application_Request__c != null) { //v1.28
                        row.put('recordId', step.Application_Request__c);
                        row.put('srNumber', step.Application_Request__r.Name);
                        row.put('isLightningService', false); // v1.36
                        row.put('reviewUrl', '/' + step.Id + '?cancelURL=' + CancelPage);
                    }
                    
                    row.put('actionType', 'Pending Step');
                    
                    String PortalSRName = '';
                    if (step.SR__c != null && step.SR__r.SR_Template__c != null &&
                    step.SR__r.SR_Template__r.Portal_Service_Request_Name__c != null) {
                        PortalSRName = step.SR__r.SR_Template__r.Portal_Service_Request_Name__c;
                    }
                    if (PortalSRName != '') {
                        row.put('actionDetail', step.Step_Name__c + ' - ' + PortalSRName);
                    } else {
                        row.put('actionDetail', step.Step_Name__c);
                    }
                    row.put('dueDate', 'Due Now');
                    
                    if (step.Owner != null && step.Owner.Name == 'MSA Counter Submissions') {
                        row.put('actionDetail', 'Pending submission of original documents - ' + (PortalSRName != '' ? PortalSRName : step.Step_Name__c));
                        row.put('reviewUrl', 'Visit DMCC Counter');
                    }
                    
                    if (step.SR_Record_Type__c == 'New_Company_Application_L2L') { // 1.32
                        row.put('actionDetail', step.Step_Name__c + ' - ' + PortalSRName);
                        row.put('reviewUrl', 'Back to NCA Process');
                    }
                    
                    if (step.SR__c != null && step.Owner != null && step.Owner.Name != null) {
                        
                        if (step.Owner.Name.indexOf('Client') > -1 && step.SR_Step__c != null &&
                        step.SR_Step__r.Step_Template_Code__c == 'PROCESS_CUSTOMER_SIGNATURE') {
                            if (step.SR__r.RecordType.DeveloperName == 'Manage_KYC_and_E_Sign_Subscription') { //v1.8
                                row.put('actionDetail', 'Pending E-signature \u2013 ' + step.SR__r.Contact_Name__c + ' - ' + PortalSRName);
                            } else {
                                row.put('actionDetail', 'Pending E-signature \u2013 ' + step.SR__r.Passport_Name__c + ' - ' + PortalSRName);
                            }
                            row.put('reviewUrl', 'Awaiting E-signature');
                        }
                        
                        if (step.Owner.Name.indexOf('Client') > -1 && step.SR_Step__c != null &&
                            (step.SR_Step__r.Step_Template_Code__c == 'AWAITING_COMMENTS_ON_VIOLATIONS' ||
                        step.SR_Step__r.Step_Template_Code__c == 'ADDITIONAL_COMMENTS_ON_VIOLATIONS')) { //V1.28
                            if (String.isNotBlank(step.Application_Request__r.Related_Inspection_Id__c)) {
                                row.put('externalStatus', 'Awaiting comments on the violations imposed.');
                                row.put('reviewUrl', '/ViolationPage?Id=' + step.Application_Request__r.Related_Inspection_Id__c + '&stepId=' + step.Id);
                            } else {
                                continue;
                            }
                        }
                        
                        if (step.Owner.Name.indexOf('Client') > -1 && step.SR_Step__c != null &&
                            step.SR_Step__r.Step_Template_Code__c == 'DDS_CANCELLATION' &&
                        step.Summary__c == 'DDS Cancellation by Customer') {
                            row.put('reviewUrl', '/apex/DDSDetailPage?cancelDDS=' + step.SR__c);
                            row.put('actionDetail', 'DDS Cancellation for Lease - ' + step.SR__r.Lease__r.Lease_Number__c);
                        }
                        
                        if (step.Owner.Name.indexOf('Client') > -1 && step.SR_Step__c != null &&
                            step.SR_Step__r.Step_Template_Code__c == 'APPROVE_REQUEST' &&
                        step.Summary__c == 'DDS Registration by Customer') {
                            row.put('reviewUrl', '/apex/DDSDetailPage?srpId=' + step.SR__r.Lease__c);
                            row.put('actionDetail', 'DDS Registeration for Lease - ' + step.SR__r.Lease__r.Lease_Number__c);
                        }
                        
                        if (step.Owner.Name.indexOf('Client') > -1 && step.SR_Step__c != null &&
                            step.SR_Step__r.Step_Template_Code__c == 'NOTIFY_CUSTOMER' &&
                        step.Summary__c == 'Re-upload DDS Document') {
                            row.put('reviewUrl', '/apex/DDSDetailPage');
                            row.put('actionDetail', 'DDS Mandate - ' + step.Summary__c);
                        }
                        
                    }
                    
                    rows.add(row);
                }
            }
        }
        
        
        // ── Lease Renewal (non-OLA) ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Lease Renewal') {
            for (Lease__c lease : leaseList) {
                if (lease.Space_Type__c != 'OLA') {
                    String RenewalId = objcs.GetRecordTypeId('Lease-Renew');
                    Boolean SRExists = mapSubmittedSRs.containsKey(lease.Id) && mapSubmittedSRs.get(lease.Id).contains(RenewalId);
                    if (SRExists == false || System.test.isRunningTest()) {
                        if (lease.Lease_Termination_Date__c != null) {
                            String msg = 'Expiring';
                            if (lease.Lease_Termination_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('actionType', 'Lease Renewal');
                            row.put('leaseId', lease.Id);
                            row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                            row.put('recordTypeId', RenewalId);
                            row.put('cancelUrl', 'not applicable');
                            row.put('actionDetail', 'Company Lease ' + msg + ' on ' + lease.Lease_Termination_Date__c.format());
                            row.put('dueDate', String.valueOf(lease.Lease_Termination_Date__c.format()));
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
                    String RenewalId = objcs.GetRecordTypeId('Renew Outdoor License Agreement');
                    Boolean SRExists = false;
                    
                    if (mapSubmittedSRs.containsKey(leaseOLA.Id) &&
                    mapSubmittedSRs.get(leaseOLA.Id).contains(RenewalId)) {
                        SRExists = true;
                    }
                    else if (leaseOLA.parent_lease__c != null &&
                        mapSubmittedSRs.containsKey(leaseOLA.parent_lease__c) &&
                    mapSubmittedSRs.get(leaseOLA.parent_lease__c).contains(RenewalId)) {
                        SRExists = true;
                    }
                    if (SRExists == false || System.test.isRunningTest()) {
                        if (leaseOLA.Lease_Termination_Date__c != null) {
                            String msg = 'Expiring';
                            if (leaseOLA.Lease_Termination_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('leaseId', leaseOLA.Id);
                            row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId + '&RecId=' + leaseOLA.Id);
                            row.put('cancelUrl', 'not applicable');
                            row.put('recordTypeId', RenewalId);
                            row.put('actionType', 'Renew Expired OLA Lease');
                            row.put('actionDetail', leaseOLA.Lease_Number__c + '  -  ' + 'OLA Lease ' + msg + ' on ' + leaseOLA.Lease_Termination_Date__c.format());
                            row.put('dueDate', String.valueOf(leaseOLA.Lease_Termination_Date__c.format()));
                            rows.add(row);
                        }
                    }
                }
            }
        }
        
        // ── Business Directory Update ─────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Business Directory Update') {
            if (accList.size() > 0 && accList[0].Business_Directory_Updated_Date__c != null) {
                Date finEndDate = accList[0].Business_Directory_Updated_Date__c.addYears(1);
                Date pubStartDate = finEndDate.addMonths(-3);
                if (System.today() >= pubStartDate && System.today() <= finEndDate) {
                    String RenewalId = objcs.GetRecordTypeId('BusinessDirectory-Renew');
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting update.');
                    row.put('actionType', 'Business Directory Update');
                    row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                    row.put('recordTypeId', RenewalId);
                    row.put('cancelUrl', 'not applicable');
                    row.put('actionDetail', 'Business Directory Last Updated on ' + accList[0].Business_Directory_Updated_Date__c.format());
                    row.put('dueDate', String.valueOf(finEndDate.format()));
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
                    Date finStartDate = accList[0].MOA_Issued_Date__c;
                    String msg = '';
                    if (finStartDate != null) {
                        msg = 'Audited Financial Submissions for the period ' + accList[0].MOA_Issued_Date__c.format() + ' - ' + finEndDate.format() + ' is due on or before ' + FinDueDate.format();
                    } else {
                        msg = 'Audited Financial Submissions is due on or before ' + FinDueDate.format();
                    }
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting submission.');
                    row.put('actionType', 'Audited Financials Submission');
                    //V1.43
                    // row.put('renewUrl', Label.NewLEXSwithURL + '/submit-afs?RecordType=' +
                    //     Schema.SObjectType.Application_Request__c.getRecordTypeInfosByDeveloperName()
                    //     .get('Apply_to_submit_audited_financial_report').getRecordTypeId() +
                    //     '%26accountid=' + accList[0].Id);
                    row.put('cancelUrl', 'not applicable');
                    row.put('actionDetail', msg);
                    row.put('dueDate', String.valueOf(FinDueDate.format()));
                    rows.add(row);
                }
            }
        }
        
        // ── License Renewal ───────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'License Renewal') {
            for (License__c license : licList) {
                String RenewalId = objcs.GetRecordTypeId('License-Renew');
                String CancelId = objcs.GetRecordTypeId('License-Cancel');
                Boolean SRExists = mapSubmittedSRs.containsKey(license.Id) && mapSubmittedSRs.get(license.Id).contains(RenewalId);
                if (SRExists == false || System.test.isRunningTest()) {
                    if (license.License_Expiry_Date__c != null) {
                        String msg = 'Expiring';
                        if (license.License_Expiry_Date__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('actionType', 'License Renewal');
                        row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('recordTypeId', RenewalId);
                        row.put('cancelRecTypeId', CancelId);
                        row.put('cancelUrl', '/' + SRPrefix + '/e?RecordType=' + CancelId);
                        row.put('actionDetail', 'Company License ' + license.Name + ' ' + msg + ' on ' + license.License_Expiry_Date__c.format());
                        row.put('dueDate', String.valueOf(license.License_Expiry_Date__c.format()));
                        rows.add(row);
                    }
                }
            }
        }
        
        // ── Insurance Renewal ─────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Insurance Renewal') {
            for (License_Permit__c licensePermit : licensePermitList) {
                String RenewalId = objcs.GetRecordTypeId('Insurance-Renew');
                Boolean SRExists = mapSubmittedSRs.containsKey(licensePermit.License__c) && mapSubmittedSRs.get(licensePermit.License__c).contains(RenewalId);
                
                if (SRExists == false || System.test.isRunningTest()) {
                    String msg = 'Expiring';
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting renewal.');
                    row.put('actionType', 'Insurance Renewal');
                    row.put('renewUrl', '/InsuranceDetailsCmpVF');
                    row.put('cancelUrl', 'not applicable');
                    row.put('recordTypeId', RenewalId);
                    row.put('actionDetail', 'Insurance for ' + licensePermit.License__r.Name + ' ' + msg + ' on ' + licensePermit.Date_To__c.format());
                    row.put('dueDate', String.valueOf(licensePermit.Date_To__c.format()));
                    rows.add(row);
                }
            }
        }
        
        // ── KYC Update ────────────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'KYC Update') {
            for (Service_Request__c sr : lstDraftSRs) {
                Map<String, Object> row = makeRow();
                row.put('externalStatus', 'Awaiting KYC Update.');
                row.put('srNumber', sr.Name);
                row.put('actionType', 'KYC Update');
                row.put('recordId', sr.Id);
                row.put('cancelUrl', 'not applicable');
                row.put('dueDate', String.valueOf(Date.valueOf(sr.CreatedDate).format()));
                row.put('reviewUrl', '/' + sr.Id + '?cancelURL=' + CancelPage);
                for (Amendment__c amnd : sr.Amendments__r) {
                    row.put('actionDetail', amnd.Full_Name__c + ' Passport No - ' + amnd.Passport_No__c + ' - ' + amnd.Nationality__r.Name);
                }
                rows.add(row);
            }
        }
        
        // ── Residence Visa Expiry ─────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Residence Visa Expiry') {
            for (Document_Details__c docDetail : cecList) {
                String RenewalId = objcs.GetRecordTypeId(docDetail.DOCUMENT_TYPE__c + '-Renew');
                String CancelId = objcs.GetRecordTypeId(docDetail.DOCUMENT_TYPE__c + '-Cancel');
                Boolean SRExists = mapSubmittedSRs.containsKey(docDetail.Id) && mapSubmittedSRs.get(docDetail.Id).contains(RenewalId);
                
                if (SRExists == false || System.test.isRunningTest()) {
                    if (docDetail.EXPIRY_DATE__c != null) {
                        String msg = 'Expiring';
                        if (docDetail.EXPIRY_DATE__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('cancelUrl', '/' + SRPrefix + '/e?RecordType=' + CancelId);
                        row.put('actionType', 'Residence Visa Expiry');
                        row.put('recordTypeId', RenewalId);
                        row.put('cancelRecTypeId', CancelId);
                        row.put('actionDetail', docDetail.Passport_Name__c + ' - Visa ' + msg + ' on ' + docDetail.EXPIRY_DATE__c.format());
                        row.put('dueDate', String.valueOf(docDetail.EXPIRY_DATE__c.format()));
                        rows.add(row);
                    }
                }
            }
        }
        
        // ── Identity Card Renewal ─────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Identity Card Renewal') {
            for (Document_Details__c docDetail : picList) {
                String RenewalId = objcs.GetRecordTypeId(docDetail.DOCUMENT_TYPE__c + '-Renew');
                String CancelId = objcs.GetRecordTypeId(docDetail.DOCUMENT_TYPE__c + '-Cancel');
                Boolean SRExists = mapSubmittedSRs.containsKey(docDetail.Id) && mapSubmittedSRs.get(docDetail.Id).contains(RenewalId);
                
                if (SRExists == false || System.test.isRunningTest()) {
                    if (docDetail.EXPIRY_DATE__c != null) {
                        String msg = 'Expiring';
                        if (docDetail.EXPIRY_DATE__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl', Label.customerNewPortal + '/new-visa?RecordType=' + RenewalId + '%26RecordTypeName=Renew_An_Employment_Card_For_An_Employee_On_Father_Husband_Sponsorship');
                        row.put('cancelUrl', '/' + SRPrefix + '/e?RecordType=' + CancelId);
                        row.put('recordTypeId', RenewalId);
                        row.put('cancelRecTypeId', CancelId);
                        row.put('actionType', 'Identity Card Renewal');
                        row.put('actionDetail', docDetail.Passport_Name__c + ' - Identity Card ' + msg + ' on ' + docDetail.EXPIRY_DATE__c.format());
                        row.put('dueDate', String.valueOf(docDetail.EXPIRY_DATE__c.format()));
                        rows.add(row);
                    }
                }
            }
        }
        
        // ── Establishment Card Renewal ────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Establishment Card Renewal') {
            for (Document_Details__c docDetail : estList) {
                String RenewalId = objcs.GetRecordTypeId(docDetail.DOCUMENT_TYPE__c + '-Renew');
                Boolean SRExists = mapSubmittedSRs.containsKey(docDetail.Id) && mapSubmittedSRs.get(docDetail.Id).contains(RenewalId);
                
                if (SRExists == false || System.test.isRunningTest()) {
                    if (docDetail.EXPIRY_DATE__c != null) {
                        String msg = 'Expiring';
                        if (docDetail.EXPIRY_DATE__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('cancelUrl', 'not applicable');
                        row.put('recordTypeId', RenewalId);
                        row.put('actionType', 'Establishment Card Renewal');
                        row.put('actionDetail', 'Establishment Card ' + msg + ' on ' + docDetail.EXPIRY_DATE__c.format());
                        row.put('dueDate', String.valueOf(docDetail.EXPIRY_DATE__c.format()));
                        rows.add(row);
                    }
                }
            }
        }
        
        // ── Expired Health Insurance Details ───────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Expired Health Insurance Details') {
            for (Document_Details__c docDetail : expiredHealthDocsList) {
                String RenewalId = objcs.GetRecordTypeId(docDetail.DOCUMENT_TYPE__c);
                Boolean SRExists = mapSubmittedSRs.containsKey(docDetail.Id) && mapSubmittedSRs.get(docDetail.Id).contains(RenewalId);
                
                if (SRExists == false || System.test.isRunningTest()) {
                    if (docDetail.Health_Insurance_Expiry_Date__c != null) {
                        String msg = 'Expiring';
                        if (docDetail.Health_Insurance_Expiry_Date__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl', '/' + SRPrefix + '/e?RecordType=' + RenewalId);
                        row.put('cancelUrl', 'not applicable');
                        row.put('recordTypeId', RenewalId);
                        row.put('actionType', 'Expired Health Insurance Details');
                        row.put('actionDetail', docDetail.Contact__r.Name + ' - Health Insurance ' + msg + ' on ' + docDetail.Health_Insurance_Expiry_Date__c.format());
                        row.put('dueDate', String.valueOf(docDetail.Health_Insurance_Expiry_Date__c.format()));
                        rows.add(row);
                    }
                }
            }
        }
        
        // ── Coffee Member Renewal ──────────────────────────────────────
        /*   if (filtervalue == 'none' || filtervalue == 'Coffee Member Renewal') {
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
                String coffeeRcdTypeId = Schema.SObjectType.Application_Request__c
                    .getRecordTypeInfosByName().get('723-Commodity Coffee Centre Membership Renewal').getRecordTypeId();
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Coffee Center') {
                        String RenewalId = objcs.GetRecordTypeId(memDetails.Problem_Code__c + '-Renewal'); //Coffee Membership-Renewal
                        Boolean SRExists = mapSubmittedSRs.containsKey('Coffee Center') &&  mapSubmittedSRs.get('Coffee Center').contains(RenewalId);
                        if (!SRExists || System.test.isRunningTest()) {
                            
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('renewUrl', '/' + arPrefix + '/e?RecordType=' + coffeeRcdTypeId); //1.14
                            row.put('cancelUrl', 'not applicable');
                            row.put('recordTypeId', coffeeRcdTypeId);
                            row.put('actionType', 'Coffee Member Renewal');
                            row.put('actionDetail', 'Coffee Membership ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate', String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    }
                }
            }
        }
        
        // ── Tradeflow Application ─────────────────────────────────────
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
        
        // ── Tradeflow Renewal ──────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Tradeflow Renewal') {
            Set<String> tfCodes = new Set<String>{
                'TF-Financier',
                'TF-Owner',
                'TF-Quality Inspector',
                'TF- Vault Operator',
                'TF-Warehouse Keeper',
                'TF-DGCX'
            };
            
            Boolean activeTFMembershipExist = false;
            if (TFmembershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : TFmembershipDetailsList) {
                    if (tfCodes.contains(memDetails.Problem_Code__c) &&
                    memDetails.End_Date__c > Tradeflow_Renewal_ExpDate_Config) {
                        activeTFMembershipExist = true;
                        break;
                    }
                }
            }
            if (activeTFMembershipExist == false) {
                String tfRcdTypeId = Schema.SObjectType.Application_Request__c
                    .getRecordTypeInfosByName().get('716-Membership Renewal-TF').getRecordTypeId();
                for (Membership_Detail__c memDetails : TFmembershipDetailsList) {
                    if (!tfCodes.contains(memDetails.Problem_Code__c)) continue;
                    String RenewalId = objcs.GetRecordTypeId(memDetails.Problem_Code__c + '-Renewal');
                    Boolean SRExists = mapSubmittedSRs.containsKey('Tradeflow Membership') &&  mapSubmittedSRs.get('Tradeflow Membership').contains(RenewalId);
                    
                    
                    if (!SRExists || System.test.isRunningTest()) {
                        
                        String msg;
                        if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                        else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                        Map<String, Object> row = makeRow();
                        row.put('externalStatus', 'Awaiting renewal.');
                        row.put('renewUrl', '/' + arPrefix + '/e?RecordType=' + tfRcdTypeId); //1.14
                        row.put('cancelUrl', 'not applicable');
                        row.put('recordTypeId', tfRcdTypeId);
                        row.put('actionType', 'Tradeflow Renewal');
                        row.put('actionDetail', 'Tradeflow Membership ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                        row.put('dueDate', String.valueOf(memDetails.End_Date__c.format()));
                        rows.add(row);
                        break;
                    }
                }
            }
        }
        
        
        // ── Auditor Renewal ───────────────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Auditor Renewal') {
            Boolean activeAuditorMembershipExist = false;
            if (membershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Approved Auditor') {
                        if (memDetails.End_Date__c > Coffee_Renewal_ExpDate_Config) {
                            activeAuditorMembershipExist = true;
                        }
                    }
                }
            }
            if (activeAuditorMembershipExist == false) {
                Set<Id> existingARrecordTypess = new Set<Id>();
                String auditorRcdTypeId = Schema.SObjectType.Application_Request__c
                    .getRecordTypeInfosByName().get('113-Approved auditor renewal').getRecordTypeId();
                
                if (MapSubmittedARs.get('Approved Auditor') != null) {
                    for (Application_Request__c ar : MapSubmittedARs.get('Approved Auditor')) {
                        existingARrecordTypess.add(ar.RecordTypeId);
                    }
                }
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'Approved Auditor') {
                        String RenewalId = Schema.SObjectType.Application_Request__c
                            .getRecordTypeInfosByName().get('113-Approved auditor renewal').getRecordTypeId();
                        
                        if (!existingARrecordTypess.contains(RenewalId)  || System.test.isRunningTest()) {
                            
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('renewUrl', '/a5f/e?RecordType=' + auditorRcdTypeId); //1.14
                            row.put('cancelUrl', 'not applicable');
                            row.put('recordTypeId', auditorRcdTypeId);
                            row.put('actionType', 'Approved Auditor Renewal');
                            row.put('actionDetail', 'Approved Auditor ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate', String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    } //if Approved Auditor
                }
            }
        }
        
        // ── KP Member Renewal (1.7) ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'KP Member Renewal') { //1.7
            //1.9 check if any active Kp Membership exists
            Boolean activeKpMembershipExist = false;
            if (membershipDetailsList.size() > 0) {
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c != 'KP Membership') {
                        continue;
                    }
                    
                    if (memDetails.End_Date__c > KP_Renewal_ExpDate_Config) {
                        activeKpMembershipExist = true;
                        break;
                    }
                    
                }
            }
            //1.9 if active kp member not exists then create actions
            if (activeKpMembershipExist == false) {
                
                for (Membership_Detail__c memDetails : membershipDetailsList) {
                    if (memDetails.Problem_Code__c == 'KP Membership') { //1.18 Applicable for only KP Member records
                        String RenewalId = objcs.GetRecordTypeId(memDetails.Problem_Code__c + '-Renewal'); //KP Membership-Renewal
                        Boolean SRExists = mapSubmittedSRs.containsKey('KP Membership') &&  mapSubmittedSRs.get('KP Membership').contains(RenewalId);
                        
                        if (!SRExists || System.test.isRunningTest()) {
                            String msg;
                            if (memDetails.End_Date__c >= ThisDate) { msg = 'Expiring'; }
                            else if (memDetails.End_Date__c < ThisDate) { msg = 'Expired'; }
                            Map<String, Object> row = makeRow();
                            row.put('externalStatus', 'Awaiting renewal.');
                            row.put('renewUrl', '/KPMemberRenewalPage?Id=' + memDetails.KP_Member__c); //1.25
                            row.put('cancelUrl', 'not applicable');
                            row.put('recordTypeId', RenewalId);
                            row.put('actionType', 'KP Membership Renewal');
                            row.put('actionDetail', 'KP Membership ' + memDetails.Name + ' ' + msg + ' on ' + memDetails.End_Date__c.format());
                            row.put('dueDate', String.valueOf(memDetails.End_Date__c.format()));
                            rows.add(row);
                            break;
                        }
                    }
                }
            }
        } */
        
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
            //if clearing agent not exist - then create an action
            if (activeClearingAgentExist == false) {
                String clearingAgentRecordTypeId = objcs.GetRecordTypeId('Clearing Agent');
                Boolean SRExists = false;
                if (mapSubmittedSRs.containsKey('X608_KP_Clearing_Agent')) {
                    SRExists = true;
                }
                /*   if (SRExists == false || System.test.isRunningTest()) {
                    String clearingAgentId = Schema.SObjectType.Application_Request__c
                        .getRecordTypeInfosByName().get('608 KP Clearing Agent').getRecordTypeId();
                    Map<String, Object> row = makeRow();
                    row.put('externalStatus', 'Awaiting update.');
                    row.put('actionType', 'Clearing Agent');
                    row.put('renewUrl', '/a5f/e?RecordType=' + clearingAgentId); //1.14
                    row.put('recordTypeId', clearingAgentRecordTypeId);
                    row.put('cancelUrl', 'not applicable');
                    row.put('actionDetail', 'Declare Clearing Agent');
                    row.put('dueDate', 'Due Now');
                    rows.add(row);
                } */
            }
        }
        
        // ── Kp Terms and Conditions ───────────────────────────────────────────
        if (filtervalue == 'none' || filtervalue == 'Kp Terms and Conditions') {
            Boolean termsCondAccepted = true;
            //as we have queried account with account id, always it will return one account only
            if (accList != null && accList.size() > 0 && accList[0].Is_KP_Member__c) {
                //if account is a kp member check terms acceptance
                if (accList[0].KP_Accounts__r != null && accList[0].KP_Accounts__r.size() > 0 &&
                accList[0].KP_Accounts__r[0].Accepted_Terms_Conditions__c == false) {
                    termsCondAccepted = false;
                }
            } else { //if account is not a kp member
                termsCondAccepted = true;
            }
            if (termsCondAccepted == false) {
                Map<String, Object> row = makeRow();
                row.put('externalStatus', 'Agree');
                row.put('actionType', 'Kp Terms and Condition');
                row.put('actionDetail', 'Please read and agree');
                row.put('dueDate', 'Due Now');
                row.put('cancelUrl', 'not applicable');
                row.put('renewUrl', 'not applicable');
                rows.add(row);
            }
        }
        
        // ── Sort + paginate ───────────────────────────────────────────────────
        response.totalCount = rows.size();
        if (String.isBlank(sortBy)) { sortBy = 'dueDate'; }
        if (String.isBlank(sortDirection)) { sortDirection = 'asc'; }
        rows = sortRows(rows, sortBy, sortDirection);
        
        Integer startIdx = (offsetSize != null) ? offsetSize : 0;
        Integer endIdx = (rowSize != null) ? Math.min(startIdx + rowSize, rows.size()) : rows.size();
        for (Integer i = startIdx; i < endIdx; i++) {
            response.records.add(rows[i]);
        }
        
        
        return response;
    }
    
    // =========================================================================
    // QUERY METHODS – one per data set, mirrors original getAllActions()
    // =========================================================================
    
    private static List<Step__c> querySteps(String strAccId) {
        Set<String> ownerNames = new Set<String>{'Client Entry User', 'Client Approver', 'MSA Counter Submissions'};
        return [SELECT 
                       Id,
                       SR__r.SR_Template__r.LightningService__c,
                       SR__r.SR_Template__r.Lightning_Migrated_Date__c,
                       SR__r.Submitted_Date__c,
                       SR_Record_Type__c,
                       Name,
                       SR__c,
                       Application_Request__c,
                       Step_Name__c,
                       SR_Step__c,
                       SR__r.Lease__r.Lease_Number__c,
                       SR_Step__r.Step_Template_Code__c,
                       SR__r.Contact_Name__c,
                       Application_Request__r.Contact_Name__c,
                       Application_Request__r.Name,
                       SR__r.Lease__c,
                       SR__r.Name,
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
              //  AND Owner.Name IN :ownerNames
                AND Status_Type__c != 'End'
                AND (SR__c = null OR (SR__r.IsCancelled__c = false AND SR__r.Is_Rejected__c = false AND SR__r.isClosedStatus__c = false))
                AND (Application_Request__c = null OR (Application_Request__r.IsCancelled__c = false AND Application_Request__r.Is_Rejected__c = false AND Application_Request__r.isClosedStatus__c = false))
                ORDER BY CreatedDate DESC];
    }
    
    private static List<License__c> queryLicenses(String strAccId, Date ThisDate, Date License_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Name,
                       License_Expiry_Date__c,
                       Account__r.Name
                FROM License__c
                WHERE Account__c = :strAccId
                AND ((((License_Expiry_Date__c >= :ThisDate AND License_Expiry_Date__c <= :License_ExpDate_Config)
                    OR License_Expiry_Date__c < :ThisDate)
                    AND License_Status__c = 'Active')
                    OR (License_Status__c = 'Expired' AND License_Expiry_Date__c < TODAY))];
    }
    
    // V1.39
    private static List<License_Permit__c> queryLicensePermits(String strAccId, Date insurnaceExpDateConfig) {
        return [SELECT 
                       Id,
                       Name,
                       Date_To__c,
                       Account__r.Name,
                       Account__c,
                       License__c,
                       License__r.Name
                FROM License_Permit__c
                WHERE Account__c = :strAccId
                AND Date_To__c <= :insurnaceExpDateConfig
                AND Permit_Status__c = 'Active'
                AND Permit_Type__c = 'Insurance'];
    }
    
    private static List<Lease__c> queryLeases(String strAccId, Date ThisDate, Date Lease_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Name,
                       Space_Type__c,
                       Lease_Termination_Date__c,
                       Customer__r.Name,
                       parent_lease__c,
                       Lease_Number__c
                FROM Lease__c
                WHERE Customer__c = :strAccId
                AND ((Lease_Termination_Date__c >= :ThisDate AND Lease_Termination_Date__c <= :Lease_ExpDate_Config)
                    OR Lease_Termination_Date__c < :ThisDate)
                AND Sys_Special_Lease__c = false
                AND (Location__r.Space_Type__c = 'DBC' OR Location__r.Space_Type__c = 'OLA')
                AND Status__c = 'Active'
                AND Lease_Status__c = 'Final'
                AND RecordType.DeveloperName = 'Final_Lease'];
    }
    
    private static List<Document_Details__c> queryCECDocuments(String strAccId, Date ThisDate, Date CEC_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Passport_Name__c,
                       Contact__r.Passport_Expiry_Date__c,
                       Contact__r.Name,
                       Account__r.Name,
                       Passport_Expiry_Date__c,
                       EXPIRY_DATE__c,
                       DOCUMENT_TYPE__c
                FROM Document_Details__c
                WHERE Account__c = :strAccId
                AND ((EXPIRY_DATE__c >= :ThisDate AND EXPIRY_DATE__c <= :CEC_ExpDate_Config)
                    OR EXPIRY_DATE__c < :ThisDate)
                AND DOCUMENT_TYPE__c = 'CEC Number'
                AND Contact__c != null
                AND (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT 1000];
    }
    
    //v1.5
    private static List<Document_Details__c> queryPICDocuments(String strAccId, Date ThisDate, Date PIC_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Passport_Name__c,
                       Contact__r.Passport_Expiry_Date__c,
                       Contact__r.Name,
                       Account__r.Name,
                       Passport_Expiry_Date__c,
                       EXPIRY_DATE__c,
                       DOCUMENT_TYPE__c
                FROM Document_Details__c
                WHERE Account__c = :strAccId
                AND ((EXPIRY_DATE__c >= :ThisDate AND EXPIRY_DATE__c <= :PIC_ExpDate_Config)
                    OR EXPIRY_DATE__c < :ThisDate)
                AND DOCUMENT_TYPE__c = 'PIC'
                AND Contact__c != null
                AND (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT 1000];
    }
    
    private static List<Document_Details__c> queryEstablishmentCards(String strAccId, Date ThisDate, Date Establishment_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Passport_Name__c,
                       Contact__r.Passport_Expiry_Date__c,
                       Contact__r.Name,
                       Account__r.Name,
                       Passport_Expiry_Date__c,
                       EXPIRY_DATE__c,
                       DOCUMENT_TYPE__c
                FROM Document_Details__c
                WHERE Account__c = :strAccId
                AND ((EXPIRY_DATE__c >= :ThisDate AND EXPIRY_DATE__c <= :Establishment_ExpDate_Config)
                    OR EXPIRY_DATE__c < :ThisDate)
                AND DOCUMENT_TYPE__c = 'Establishment Card'
                AND (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT 1000];
    }
    
    // 1.10 change query limit from 1000 to 200
    private static List<Document_Details__c> queryHealthInsuranceDocs(String strAccId, Date threeMonthFrmNow) {
        return [SELECT 
                       Id,
                       Passport_Name__c,
                       Contact__r.Passport_Expiry_Date__c,
                       Contact__r.Name,
                       Contact__r.Active_Employee__c,
                       Account__r.Name,
                       Passport_Expiry_Date__c,
                       Health_Insurance_Expiry_Date__c,
                       DOCUMENT_TYPE__c
                FROM Document_Details__c
                WHERE Account__c = :strAccId
                AND Health_Insurance_Expiry_Date__c < :threeMonthFrmNow
                AND DOCUMENT_TYPE__c = 'Health Insurance'
                AND Contact__r.Active_Employee__c = true
                AND (DOCUMENT_STATUS__c = 'Active' OR DOCUMENT_STATUS__c = 'Expired')
                LIMIT 200];
    }
    
    // 1.12 added Is_KP_Member__c in soql // 1.27
    private static List<Account> queryAccount(String strAccId) {
        return [SELECT 
                       ThirdReminderDate__c,
                       Final_Submission_Date__c,
                       MOA_Issued_Date__c,
                       Financial_End_Date__c,
                       Grace_Period_End__c,
                       Business_Directory_Updated_Date__c,
                       Is_KP_Member__c,
                       Lead_Id__r.RecordType.DeveloperName,
                       (SELECT Id, Name FROM Clearing_Agents__r),
                       (SELECT Id, Accepted_Terms_Conditions__c FROM KP_Accounts__r)
                FROM Account
                WHERE Id = :strAccId];
    }
    
    // 1.7, 1.9 – KP Membership / Coffee Center / Approved Auditor memberships
    private static List<Membership_Detail__c> queryKPCoffeeMemberships(String strAccId, Date ThisDate, Date KP_Renewal_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Name,
                       Start_Date__c,
                       Account__c,
                       End_Date__c,
                       Problem_Code__c,
                       Service_Request__c,
                     //  KP_Member__c,
                       Extended_Grace_Period_Date__c
                FROM Membership_Detail__c
                WHERE Problem_Code__c IN ('KP Membership', 'Coffee Center', 'Approved Auditor')
                AND Account__c = :strAccId
                AND ((End_Date__c >= :ThisDate AND End_Date__c <= :KP_Renewal_ExpDate_Config)
                    OR End_Date__c < :ThisDate
                    OR End_Date__c > :KP_Renewal_ExpDate_Config)
                AND STATUS__c NOT IN ('Cancelled', 'Rejected', 'Terminated', 'Under Terminated', 'Inactive')
                ORDER BY End_Date__c DESC];
    }
    
    // 1.21 – Tradeflow memberships
    private static List<Membership_Detail__c> queryTFMemberships(String strAccId, Date ThisDate, Date Tradeflow_Renewal_ExpDate_Config) {
        return [SELECT 
                       Id,
                       Name,
                       Start_Date__c,
                       Account__c,
                       End_Date__c,
                       Problem_Code__c,
                       Service_Request__c,
                       Applicant_Type__c,
                       Extended_Grace_Period_Date__c //1.33
                FROM Membership_Detail__c
                WHERE Problem_Code__c IN ('TF-Financier', 'TF-Owner', 'TF-Quality Inspector',
                                         'TF- Vault Operator', 'TF-Warehouse Keeper', 'TF-DGCX') //V1.23
                AND Account__c = :strAccId
                AND ((End_Date__c >= :ThisDate AND End_Date__c <= :Tradeflow_Renewal_ExpDate_Config)
                    OR End_Date__c < :ThisDate
                    OR End_Date__c > :Tradeflow_Renewal_ExpDate_Config)
                AND End_Date__c > :ThisDate.addYears(-1) //V1.24
                AND STATUS__c NOT IN ('Cancelled', 'Rejected', 'Terminated', 'Under Terminated', 'Inactive')
                ORDER BY End_Date__c DESC];
    }
    
    // v1.26 – UBO relationships
    private static List<Relationship__c> queryUBORelationships(String strAccId) {
        return [SELECT 
                       Id,
                       Relationship_Type__c,
                       Object_Contact__c,
                       Object_Account__c,
                       Object_Account__r.UBO_Declared_On__c,
                       Subject_Account__r.UBO_Notification_Date__c,
                       Subject_Account__c,
                       Active__c,
                       UBO_Of__c
                FROM Relationship__c
                WHERE Subject_Account__c = :strAccId
                AND (Active__c = true OR Ter_Date__c > TODAY)
                AND Relationship_Type__c IN ('ShareHolder Of', 'PARENT OF')
                AND Object_Account__c != null
                AND Object_Account__r.UBO_Declared_On__c = null
                AND Subject_Account__r.UBO_Notification_Date__c != null
                AND Subject_Account__r.UBO_Notification_Date__c <= TODAY];
    }
    
    private static List<Service_Request__c> queryUBOServiceRequests(String strAccId) {
        return [SELECT 
                       Id
                FROM Service_Request__c
                WHERE Customer__c = :strAccId
                AND RecordType.DeveloperName = 'X291_Declare_Ultimate_Beneficial_Owner'
                AND Submitted_Date__c != null
                AND isClosedStatus__c = false
                AND IsCancelled__c = false
                AND Is_Rejected__c = false];
    }
    
    // v1.28
    private static List<Inspection__c> queryInspections(String strAccId) {
        return [SELECT 
                       Id,
                       Physical_Inspection_Request__r.Name,
                       Remote_Inspection_Start_Date__c,
                       Physical_Inspection_Request__c,
                       All_Violations__c,
                       Status__c,
                       Total_Penalty_Violations_in_AED__c,
                       RecordType.DeveloperName,
                       Remote_Inspection_Request__c,
                       Physical_Inspection_Request__r.External_Status_Name__c,
                       Remote_Inspection_Request__r.External_Status_Name__c
                FROM Inspection__c
                WHERE Company_Name__c = :strAccId
                AND ((RecordType.DeveloperName = 'Physical_Inspection'
                     AND Physical_Inspection_Request__c != null
                     AND Physical_Inspection_Request__r.External_Status_Name__c = 'Draft')
                     OR (RecordType.DeveloperName = 'Remote_Inspection'
                     AND (Remote_Inspection_Request__c = null
                     OR Remote_Inspection_Request__r.External_Status_Name__c = 'Draft')))];
    }
    
    private static List<SR_Price_Item__c> querySRPriceItems(String strAccId, Date threeMonthFrmNow, Date dueDate) {
        return [SELECT 
                       Id,
                       ServiceRequest__r.RecordType.Name,
                       Due_Date__c,
                       Name
                FROM SR_Price_Item__c
                WHERE Package_Subscription__c != null
                AND Status__c = 'Invoiced'
                AND Term_Name__c != 'Immediate'
                AND X2nd_Installment__c != null
                AND Due_Date__c < :threeMonthFrmNow
                AND Due_Date__c > :dueDate
                AND ServiceRequest__r.RecordType.Name = '201-New Company Application L2L'
                AND ServiceRequest__r.Customer__c = :strAccId
                AND DDS_Mandate_Created__c = false
                AND DDS_Not_Required__c = false];
    }
    
    private static List<Lease__c> queryDDSLeases(String strAccId, Date threeMonthFrmNow, Date dueDate) {
        return [SELECT 
                       Id,
                       Name,
                       Lease_Termination_Date__c,
                       Customer__r.Name,
                       Lease_Number__c,
                       Request_Type__c,
                       (SELECT Id,
                               Name,
                               Installment_Amount__c,
                               Tax_Amount__c,
                               Price__c,
                               Start_Date__c,
                               Is_Final__c,
                               Transaction_Date__c
                        FROM Lease_Payment_Terms1__r
                        WHERE LPT_Status__c = 'Processing'
                        AND Is_Final__c = true
                        AND (Payment_Purpose__c = 'Rent' OR Payment_Purpose__c = 'Service Charge')
                        AND ((Start_Date__c < :threeMonthFrmNow AND Transaction_Date__c < :threeMonthFrmNow)
                            OR DDS_Opt_In__c = true)
                        AND Start_Date__c > :dueDate
                        AND Transaction_Date__c > :dueDate
                        AND Installment_Amount__c > 0
                        AND RecordType.Name = 'Lease Payment Lines'
                        AND DDS_Mandate_Created__c = false
                        AND DDS_Not_Required__c = false)
                FROM Lease__c
                WHERE Status__c = 'Active'
                AND RecordType.Name = 'Final Lease'
                AND Lease_Status__c = 'Final'
                AND Customer__c = :strAccId
                AND (NOT Building_Name_F__c LIKE '%ONE JLT%')];
    }
    
    // V1.27 – Tradeflow Application inline queries extracted into dedicated methods
    private static List<Membership_Detail__c> queryTFMembershipsForApplication(Id accId) {
        return [SELECT 
                       Id
                FROM Membership_Detail__c
                WHERE Account__c = :accId
                AND Problem_Code__c LIKE '%TF-%'];
    }
    
    private static List<Application_Request__c> queryTFApplicationRequests(Id accId) {
        return [SELECT 
                       Id,
                       External_Status_Code__c
                FROM Application_Request__c
                WHERE Record_Type_Name__c = 'X715_Membership_Form_TF'
                AND Customer__c = :accId
                AND External_Status_Code__c NOT IN ('Closed', 'Cancelled', 'Rejected')];
    }
    
    private static Map<String, Set<Id>> queryMapSubmittedSRs(String strAccId) {
        
        Map<String, Set<Id>> mapSubmittedSRs = new Map<String, Set<Id>>();
        Set<String> setRecordTypes = getCSRecordTypes();
        
        if (!setRecordTypes.isEmpty()) {
            
            String draftStatus = 'Draft';
            
            for (Service_Request__c sr : [
            SELECT Id,
                   Membership_Number__c,
                   RecordTypeId,
                   RecordType.DeveloperName,
                   Document_Detail__c,
                   Contact__c,
                   License__c,
                   Lease__c,
                   Lease__r.Parent_Lease__c,
                   Membership_Type__c
            FROM Service_Request__c
            WHERE Customer__c = :strAccId
            AND RecordType.DeveloperName IN :setRecordTypes
            AND External_Status_Name__c != :draftStatus
            AND IsClosedStatus__c = false
            AND Is_Rejected__c = false
            AND IsCancelled__c = false
        ]) {
                
                
                if (sr.Document_Detail__c != null) {
                    
                    if (!mapSubmittedSRs.containsKey(sr.Document_Detail__c)) {
                        mapSubmittedSRs.put(sr.Document_Detail__c, new Set<Id>());
                    }
                    mapSubmittedSRs.get(sr.Document_Detail__c).add(sr.RecordTypeId);
                }
                
                else if (sr.License__c != null) {
                    
                    if (!mapSubmittedSRs.containsKey(sr.License__c)) {
                        mapSubmittedSRs.put(sr.License__c, new Set<Id>());
                    }
                    mapSubmittedSRs.get(sr.License__c).add(sr.RecordTypeId);
                }
                
                
                else if (sr.Lease__c != null) {
                    
                    if (!mapSubmittedSRs.containsKey(sr.Lease__c)) {
                        mapSubmittedSRs.put(sr.Lease__c, new Set<Id>());
                    }
                    mapSubmittedSRs.get(sr.Lease__c).add(sr.RecordTypeId);
                    
                    if (sr.Lease__r != null && sr.Lease__r.Parent_Lease__c != null) {
                        
                        if (!mapSubmittedSRs.containsKey(sr.Lease__r.Parent_Lease__c)) {
                            mapSubmittedSRs.put(sr.Lease__r.Parent_Lease__c, new Set<Id>());
                        }
                        mapSubmittedSRs.get(sr.Lease__r.Parent_Lease__c).add(sr.RecordTypeId);
                    }
                }
                
                else if (sr.Membership_Type__c == 'KP Membership') {
                    
                    if (!mapSubmittedSRs.containsKey('KP Membership')) {
                        mapSubmittedSRs.put('KP Membership', new Set<Id>());
                    }
                    mapSubmittedSRs.get('KP Membership').add(sr.RecordTypeId);
                }
                
                else if (sr.RecordType.DeveloperName == 'X608_KP_Clearing_Agent') {
                    
                    if (!mapSubmittedSRs.containsKey('X608_KP_Clearing_Agent')) {
                        mapSubmittedSRs.put('X608_KP_Clearing_Agent', new Set<Id>());
                    }
                    mapSubmittedSRs.get('X608_KP_Clearing_Agent').add(sr.RecordTypeId);
                }
                else if (sr.Membership_Type__c == 'TF-Financier' ||
                    sr.Membership_Type__c == 'TF-Owner' ||
                    sr.Membership_Type__c == 'TF-Quality Inspector' ||
                    sr.Membership_Type__c == 'TF- Vault Operator' ||
                sr.Membership_Type__c == 'TF-Warehouse Keeper') {
                    
                    if (!mapSubmittedSRs.containsKey('Tradeflow Membership')) {
                        mapSubmittedSRs.put('Tradeflow Membership', new Set<Id>());
                    }
                    mapSubmittedSRs.get('Tradeflow Membership').add(sr.RecordTypeId);
                }
            }
        }
        
        return mapSubmittedSRs;
    }
    
    
    private static Map<String, List<Application_Request__c>> queryMapSubmittedARs(String strAccId) {
        Map<String, List<Application_Request__c>> MapSubmittedARs = new Map<String, List<Application_Request__c>>();
        Set<String> setRecordTypes = getCSRecordTypes();
        if (!setRecordTypes.isEmpty()) {
            for (Application_Request__c ar : [SELECT 
                                                       Id,
                                                       Membership_Number__c,
                                                       RecordTypeId,
                                                       RecordType.DeveloperName,
                                                       Membership_Type__c
                                                FROM Application_Request__c
                                                WHERE Customer__c = :strAccId
                                                AND RecordType.DeveloperName IN :setRecordTypes
                                                AND IsClosedStatus__c = false
                                                AND Is_Rejected__c = false
                                                AND IsCancelled__c = false]) {
                List<Application_Request__c> lstAR = new List<Application_Request__c>();
                if (ar.Membership_Type__c == 'Approved Auditor') {
                    if (MapSubmittedARs.get('Approved Auditor') != null) { lstAR = MapSubmittedARs.get('Approved Auditor'); }
                    lstAR.add(ar); MapSubmittedARs.put('Approved Auditor', lstAR);
                } else if (ar.Membership_Type__c == 'KP Membership') {
                    if (MapSubmittedARs.get('KP Membership') != null) { lstAR = MapSubmittedARs.get('KP Membership'); }
                    lstAR.add(ar); MapSubmittedARs.put('KP Membership', lstAR);
                } else if (ar.RecordType.DeveloperName == 'X608_KP_Clearing_Agent') {
                    lstAR = MapSubmittedARs.get('X608_KP_Clearing_Agent') != null ? MapSubmittedARs.get('X608_KP_Clearing_Agent') : new List<Application_Request__c>();
                    lstAR.add(ar); MapSubmittedARs.put('X608_KP_Clearing_Agent', lstAR);
                } else if (ar.Membership_Type__c == 'TF-Financier' || ar.Membership_Type__c == 'TF-Owner' ||
                ar.Membership_Type__c == 'TF-Quality Inspector' || ar.Membership_Type__c == 'TF- Vault Operator' ||
                ar.Membership_Type__c == 'TF-Warehouse Keeper') {
                    if (MapSubmittedARs.get('Tradeflow Membership') != null) { lstAR = MapSubmittedARs.get('Tradeflow Membership'); }
                    lstAR.add(ar); MapSubmittedARs.put('Tradeflow Membership', lstAR);
                }
            }
        }
        return MapSubmittedARs;
    }
    
    // v1.6 – Draft KYC SRs
    private static List<Service_Request__c> queryDraftKYCSRs(String strAccId) {
        List<Service_Request__c> lstDraftSRs = new List<Service_Request__c>();
        if (String.isNotBlank(strAccId)) {
            for (Service_Request__c sr : [SELECT 
                                                 Id,
                                                 Name,
                                                 CreatedDate,
                                                 Membership_Number__c,
                                                 Sys_AnnualKYCSR__c,
                                                 RecordType.DeveloperName,
                                                 External_Status_Name__c,
                                                 (SELECT Id, Full_Name__c, Nationality__r.Name, Passport_No__c FROM Amendments__r LIMIT 1)
                                          FROM Service_Request__c
                                          WHERE Customer__c = :strAccId
                                          AND External_Status_Name__c = 'Draft'
                                          AND RecordType.DeveloperName IN ('Manage_KYC_and_E_Sign_Subscription')]) {
                if (sr.RecordType.DeveloperName == 'Manage_KYC_and_E_Sign_Subscription' && sr.Sys_AnnualKYCSR__c == true) {
                    lstDraftSRs.add(sr);
                }
            }
        }
        return lstDraftSRs;
    }
    
    private static Set<String> getCSRecordTypes() {
        Set<String> setRecordTypes = new Set<String>();
        Map<String, My_Actions_CS__c> csMap = My_Actions_CS__c.getAll();
        if (csMap != null) {
            for (My_Actions_CS__c cs : csMap.values()) {
                if (String.isNotBlank(cs.RecordType_API_Name__c)) {
                    setRecordTypes.add(cs.RecordType_API_Name__c);
                }
            }
        }
        return setRecordTypes;
    }
    
    private static String getAccountIdForUser(String userId) {
        List<User> u = [SELECT 
                               Account_Id__c
                        FROM User
                        WHERE Id = :userId
                        LIMIT 1];
        return (!u.isEmpty() && u[0].Account_Id__c != null) ? u[0].Account_Id__c : null;
    }
    
    
    
    // =========================================================================
    // COLUMN DEFINITIONS
    // =========================================================================
    private static List<Map<String, Object>> buildMyActionsColumns() {
        return new List<Map<String, Object>>{
            makeCol('SR Number', 'srNumber', 'text', true),
            makeCol('Category', 'actionType', 'text', true),
            //makeCol('Action Details', 'externalStatus', 'text', true),
            makeCol('Action Details', 'actionDetail', 'text', true),
            makeCol('Due Date', 'dueDate', 'text', true)
        };
    }
    
    private static Map<String, Object> makeCol(String label, String fieldName, String type, Boolean sortable) {
        return new Map<String, Object>{ 'label' => label, 'fieldName' => fieldName, 'type' => type, 'sortable' => sortable };
    }
    
    private static Map<String, Object> makeRow() {
        return new Map<String, Object>();
    }
    
    private static Map<String, Date> getAllExpiryDates() {
        Map<String, System_Parameters__c> params = System_Parameters__c.getAll();
        Date today = System.today();
        
        return new Map<String, Date>{
            'Establishment' => today.addDays(getParamInt(params, 'Establishment_Card_Due_Days', 90)),
            'CEC' => today.addDays(getParamInt(params, 'CEC_Due_Days', 90)),
            'PIC' => today.addDays(getParamInt(params, 'PIC_Due_Days', 30)),
            'Lease' => today.addDays(getParamInt(params, 'Lease_Due_Days', 90)),
            'License' => today.addDays(getParamInt(params, 'License_Due_Days', 90)),
            'Insurance' => today.addDays(getParamInt(params, 'Insurance_Due_Days', 30)),
            'KP' => today.addDays(getParamInt(params, 'KP_Renewal_Due_Days', 90)),
            'Coffee' => today.addDays(getParamInt(params, 'CoffeeMember_Renewal_Due_Days', 90)),
            'Tradeflow' => today.addDays(getParamInt(params, 'TF_Renewal_Due_Days', 90))
        };
    }
    
    private static Integer getParamInt(Map<String, System_Parameters__c> params, String key, Integer defaultVal) {
        return (params.containsKey(key) && params.get(key).Value__c != null && params.get(key).Value__c.isNumeric())
            ? Integer.valueOf(params.get(key).Value__c) : defaultVal;
    }
    
    private static List<Map<String, Object>> sortRows(List<Map<String, Object>> rows, String sortBy, String sortDirection) {
        Boolean ascCheck = sortDirection.equalsIgnoreCase('asc');
        for (Integer i = 1; i < rows.size(); i++) {
            Map<String, Object> cur = rows[i];
            String curV = String.valueOf(cur.get(sortBy) != null ? cur.get(sortBy) : '');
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
    
    private static Map<String, Object> buildRow(SObject sob, List<String> fieldPaths) {
        Map<String, Object> row = new Map<String, Object>();
        
        row.put('Id', sob.get('Id'));
        
        for (String field : fieldPaths) {
            
            if (field.contains('.')) {
                List<String> parts = field.split('\\.');
                SObject parentObj = sob.getSObject(parts[0]);
                
                row.put(field, parentObj != null ? parentObj.get(parts[1]) : null);
                
            } else {
                row.put(field, sob.get(field));
            }
        }
        
        return row;
    }
    
    
    
}