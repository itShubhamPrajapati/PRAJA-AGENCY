import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';

/// WhatsApp sharing utilities for ticket information
class WhatsAppUtils {
  /// Share ticket details on WhatsApp
  /// Constructs a formatted message with ticket PNR, From, To, Date, Amount
  static Future<bool> shareTicketOnWhatsApp(
    BuildContext context,
    Customer customer,
    Ticket ticket,
  ) async {
    try {
      // Clean phone number - remove any non-digit characters
      final phoneDigits = customer.phoneNumber.replaceAll(RegExp(r'\D'), '');
      
      // Ensure phone has country code (India default)
      String phoneWithCode = phoneDigits;
      if (!phoneDigits.startsWith('91') && phoneDigits.length == 10) {
        phoneWithCode = '91$phoneDigits';
      }
      
      // Build formatted message
      final message = _buildTicketMessage(ticket);
      final encodedMessage = Uri.encodeComponent(message);
      
      // Construct WhatsApp URL
      final Uri whatsappUri = Uri.parse('https://wa.me/$phoneWithCode?text=$encodedMessage');
      
      // Try to launch WhatsApp
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
        return true;
      } else {
        // WhatsApp not installed
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp is not installed. Please install WhatsApp to share tickets.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      // Error launching WhatsApp
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open WhatsApp: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  /// Build formatted ticket message for WhatsApp
  static String _buildTicketMessage(Ticket ticket) {
    final dateStr = '${ticket.travelDate.day}/${ticket.travelDate.month}/${ticket.travelDate.year}';
    
    return '''🎫 *Ticket Details*

*PNR:* ${ticket.pnrNumber}
*From:* ${ticket.fromStation}
*To:* ${ticket.toStation}
*Date:* $dateStr
*Time:* ${ticket.travelTime}
*Type:* ${ticket.ticketType.displayName}
*Amount:* ₹${ticket.price.toStringAsFixed(0)}

Thank you for booking with us!''';
  }

  /// Quick share - share simple text message on WhatsApp
  static Future<bool> shareTextOnWhatsApp(
    BuildContext context,
    String phoneNumber,
    String message,
  ) async {
    try {
      final phoneDigits = phoneNumber.replaceAll(RegExp(r'\D'), '');
      String phoneWithCode = phoneDigits;
      if (!phoneDigits.startsWith('91') && phoneDigits.length == 10) {
        phoneWithCode = '91$phoneDigits';
      }
      
      final encodedMessage = Uri.encodeComponent(message);
      final Uri whatsappUri = Uri.parse('https://wa.me/$phoneWithCode?text=$encodedMessage');
      
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
        return true;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp is not installed'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return false;
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open WhatsApp: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }
}