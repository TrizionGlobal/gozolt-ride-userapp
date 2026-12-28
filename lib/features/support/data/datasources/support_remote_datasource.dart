import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/create_ticket_request.dart';
import '../models/support_ticket.dart';
import '../models/ticket_reply.dart';

class SupportRemoteDatasource {
  final Dio _dio;

  SupportRemoteDatasource(this._dio);

  dynamic _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic> && raw.containsKey('data')) {
      return raw['data'];
    }
    return raw;
  }

  Future<List<SupportTicket>> getTickets() async {
    final response = await _dio.get(ApiConstants.supportTickets);
    final list = _unwrap(response.data) as List<dynamic>;
    return list
        .map((e) => SupportTicket.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupportTicket> getTicketDetail(String ticketId) async {
    final response =
        await _dio.get(ApiConstants.supportTicketById(ticketId));
    return SupportTicket.fromJson(
        _unwrap(response.data) as Map<String, dynamic>);
  }

  Future<SupportTicket> createTicket(CreateTicketRequest request) async {
    final response = await _dio.post(
      ApiConstants.supportTickets,
      data: request.toJson(),
    );
    return SupportTicket.fromJson(
        _unwrap(response.data) as Map<String, dynamic>);
  }

  Future<TicketReply> replyToTicket(String ticketId, String message) async {
    final response = await _dio.post(
      ApiConstants.supportTicketReplies(ticketId),
      data: {'message': message},
    );
    return TicketReply.fromJson(
        _unwrap(response.data) as Map<String, dynamic>);
  }
}
