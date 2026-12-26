import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/dashboard_section.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import '../helpers/fake_hive_db_provider.dart';
import '../helpers/hive_test_setup.dart';

void main() {
  test(
    'legacy, unknown, omitted and repeated section ids cannot lose cards',
    () {
      final legacy = ConfigDBO.empty().toJson()..remove('dashboardOrder');
      expect(
        ConfigEntity.fromConfigDBO(ConfigDBO.fromJson(legacy)).dashboardOrder,
        DashboardSection.values,
      );
      final order = DashboardSection.fromNames([
        'lunch',
        'unknown',
        'water',
        'lunch',
      ]);
      expect(order.take(2), [DashboardSection.lunch, DashboardSection.water]);
      expect(order, unorderedEquals(DashboardSection.values));
    },
  );

  test(
    'view order survives restart without changing visibility, profiles or targets',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      registerHiveAdaptersOnce();
      Hive.init('.');
      final name = 'dashboard_${DateTime.now().microsecondsSinceEpoch}';
      var app = await Hive.openBox<ConfigDBO>(name);
      final profile = await Hive.openBox<ConfigDBO>('${name}_profile');
      final other = await Hive.openBox<ConfigDBO>('${name}_other');
      addTearDown(() => app.deleteFromDisk());
      addTearDown(profile.deleteFromDisk);
      addTearDown(other.deleteFromDisk);
      await app.put(
        'ConfigKey',
        ConfigDBO.empty()
          ..showWaterTracking = false
          ..usesRangeGauge = false,
      );
      await profile.put(
        'ConfigKey',
        ConfigDBO.empty()
          ..dailyIntakeLowerKcal = 1600
          ..dailyIntakeUpperKcal = 2000,
      );
      await other.put(
        'ConfigKey',
        ConfigDBO.empty()
          ..dailyIntakeLowerKcal = 1800
          ..dailyIntakeUpperKcal = 2200,
      );
      ConfigRepository repository(Box<ConfigDBO> box) => ConfigRepository(
        ConfigDataSource(FakeHiveDBProvider(configBox: box, appConfigBox: app)),
      );
      final order = DashboardSection.fromNames(['dinner', 'energy', 'water']);
      await AddConfigUsecase(repository(profile)).setDashboardOrder(order);
      await app.close();
      app = await Hive.openBox<ConfigDBO>(name);
      final config = await repository(profile).getConfig();
      expect(config.dashboardOrder, order);
      expect(config.showWaterTracking, isFalse);
      expect(config.usesRangeGauge, isFalse);
      expect(config.dailyIntakeLowerKcal, 1600);
      expect(config.dailyIntakeUpperKcal, 2000);
      final otherConfig = await repository(other).getConfig();
      expect(otherConfig.dailyIntakeLowerKcal, 1800);
      expect(otherConfig.dailyIntakeUpperKcal, 2200);
      await repository(other).setConfigShowWaterTracking(true);
      expect((await repository(profile).getConfig()).dashboardOrder, order);
      await repository(profile).setDashboardOrder(DashboardSection.values);
      expect(
        (await repository(other).getConfig()).dashboardOrder,
        DashboardSection.values,
      );
    },
  );
}
