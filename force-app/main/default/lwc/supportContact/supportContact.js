/******************************************************************************************************************************************
 * Description : Support Contact LWC to display support contact information and business hours.
 * Version    Date              Name                Version
 ======================================================================================================================================== 
 * V1.0       03-03-2026        Ramarao Batta        Initial Version
 *****************************************************************************************************************************************/
import { LightningElement,api } from 'lwc';

export default class SupportContact extends LightningElement {
    @api phone;
    @api email;
    @api businessHours;
    @api contactSupport;
    @api phoneLabel;
    @api emailLabel;
    @api businessHoursLabel;
}