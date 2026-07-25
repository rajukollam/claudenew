class MessageModel {
  final String id;
  final String senderId;
  final String text;
  final DateTime? sentAt;
  final List<String> deliveredTo;
  final List<String> seenBy;
  final Map<String,List<String>> reactions;
  final String? replyToId;
  final String? replyText;
  final String? replySenderId;
  final String? forwardedFromId;
  final DateTime? pinnedAt;
  final String? deletedAt;
  final String? attachmentUrl;
  final MessageAttachmentType attachmentType;
  final String? attachmentName;
  final int? attachmentSize;
  MessageModel({required this.id,required this.senderId,required this.text,required this.sentAt,required this.deliveredTo,required this.seenBy,this.reactions=const{},this.replyToId,this.replyText,this.replySenderId,this.forwardedFromId,this.pinnedAt,this.deletedAt,this.attachmentUrl,this.attachmentType=MessageAttachmentType.none,this.attachmentName,this.attachmentSize});
  factory MessageModel.fromMap(Map<String,dynamic> d)=>MessageModel(id:d['id']??'',senderId:d['sender_id']??'',text:d['text']??'',sentAt:d['sent_at']!=null?DateTime.parse(d['sent_at']):null,deliveredTo:List<String>.from(d['delivered_to']??const[]),seenBy:List<String>.from(d['seen_by']??const[]),reactions:_reactionsFrom(d['reactions']),replyToId:d['reply_to_id'],replyText:d['reply_text'],replySenderId:d['reply_sender_id'],forwardedFromId:d['forwarded_from_id'],pinnedAt:d['pinned_at']!=null?DateTime.parse(d['pinned_at']):null,deletedAt:d['deleted_at'],attachmentUrl:d['attachment_url'],attachmentType:_attachmentTypeFrom(d['attachment_type']),attachmentName:d['attachment_name'],attachmentSize:d['attachment_size']==null?null:(d['attachment_size'] as num).toInt());
  Map<String,dynamic> toMap()=>{'id':id,'sender_id':senderId,'text':text,'sent_at':sentAt?.toIso8601String(),'delivered_to':deliveredTo,'seen_by':seenBy,'reactions':reactions,'reply_to_id':replyToId,'reply_text':replyText,'reply_sender_id':replySenderId,'forwarded_from_id':forwardedFromId,'pinned_at':pinnedAt?.toIso8601String(),'deleted_at':deletedAt,'attachment_url':attachmentUrl,'attachment_type':attachmentType==MessageAttachmentType.none?null:attachmentType.name,'attachment_name':attachmentName,'attachment_size':attachmentSize};
  static Map<String,List<String>> _reactionsFrom(dynamic v){if(v is! Map)return const{};return v.map((k,u)=>MapEntry(k.toString(),List<String>.from(u is List?u:const[])));}
  static MessageAttachmentType _attachmentTypeFrom(dynamic v){switch(v?.toString()){case 'image':return MessageAttachmentType.image;case 'file':return MessageAttachmentType.file;default:return MessageAttachmentType.none;}}
  bool get hasAttachment=>attachmentType!=MessageAttachmentType.none;
  bool get isImageAttachment=>attachmentType==MessageAttachmentType.image;
  bool get isFileAttachment=>attachmentType==MessageAttachmentType.file;
  bool isDeliveredTo(String uid)=>deliveredTo.contains(uid);
  bool isSeenBy(String uid)=>seenBy.contains(uid);
}
enum MessageAttachmentType{none,image,file}
