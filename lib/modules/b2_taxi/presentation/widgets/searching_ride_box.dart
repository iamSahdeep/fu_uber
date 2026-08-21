import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/ui_notifiers_provider.dart';
import 'package:provider/provider.dart';

class SearchingRideBox extends StatefulWidget {
  const SearchingRideBox({Key? key}) : super(key: key);

  @override
  _SearchingRideBoxState createState() => _SearchingRideBoxState();
}

class _SearchingRideBoxState extends State<SearchingRideBox>
    with SingleTickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    final uiNotifier = Provider.of<UINotifiersProvider>(context);
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Card(
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16.0),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text(
                  "Searching for a Ride",
                  style: TextStyle(color: Colors.black, fontSize: 20),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                    constraints: const BoxConstraints(maxHeight: 2.0),
                    child: const LinearProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      backgroundColor: AppColors.primary,
                    )),
              ),
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text(
                  "It may take few minutes, according to the availability",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: ElevatedButton(
                          onPressed: () {
                            uiNotifier.searchingRideNotify();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                          child: const Text(
                            "Cancel",
                            style: TextStyle(color: Colors.white, fontSize: 20),
                          )),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
