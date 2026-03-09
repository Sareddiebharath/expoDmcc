/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : MyActionsDataTableController
 * Author          : Bharath reddy
 * Created Date    : Mar 2, 2026
 * Last Modified By: Bharath reddy
 * Last Modified On: Mar 2, 2026
 * Description     : 
 * Test class      : MyActionsDataTableControllerTest
 *
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Mar 2, 2026  │ Bharath Reddy   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public class MyActionsDataTableController {

	 public class DataTableResponse {
        @AuraEnabled public List<Map<String, Object>> records;
        @AuraEnabled public List<Map<String, String>> columns;
    }

    @AuraEnabled(cacheable=true)
    public static DataTableResponse getData(String objectName, String fieldSetName ,String sortBy, String sortDirection ,Integer rowSize,Integer offsetSize) {

        DataTableResponse response = new DataTableResponse();
        response.records = new List<Map<String, Object>>();
        response.columns = new List<Map<String, String>>();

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
            col.put('label', f.getLabel());
            col.put('fieldName', f.getFieldPath());
            col.put('type', String.valueOf(f.getType()));

            response.columns.add(col);
        }
        if (String.isBlank(sortBy) && !fieldPaths.isEmpty()) {
        sortBy = fieldPaths[0];   // first fieldset column
        sortDirection = 'DESC';
}
        // Build SOQL
        String query = 'SELECT Id,' + String.join(fieldPaths, ',') + ' FROM ' + objectName ;
		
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
            Map<String, Object> row = new Map<String, Object>();
            row.put('Id', sob.get('Id'));

            for (String field : fieldPaths) {
                row.put(field, sob.get(field));
            }

            response.records.add(row);
        }

        return response;
    }

}